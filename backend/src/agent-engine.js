import { BadRequestError, VantageError } from './errors.js';
import { validateDashboardSpec } from './dashboard-validator.js';

const INTENTS = new Set(['explain_move', 'overlay', 'analogs']);
const DEFAULT_NORMALIZATION = 'zScore';
const NORMALIZATION_VALUES = new Set(['zScore', 'percentChange']);

export class AgentEngine {
  async buildSpec() {
    throw new Error('AgentEngine.buildSpec must be implemented by a subclass.');
  }
}

export class DeterministicAgentEngine extends AgentEngine {
  async buildSpec(input, repository) {
    const request = normalizeAgentRequest(input, repository);
    const spec = buildDeterministicSpec(request, repository);
    return validateDashboardSpec(spec, repository);
  }
}

export class ClaudeAgentEngine extends AgentEngine {
  async buildSpec() {
    throw new VantageError(
      'CLAUDE_ENGINE_NOT_CONFIGURED',
      'ClaudeAgentEngine is a deliberate seam for post-P0 LLM integration. Use DeterministicAgentEngine for the prototype.',
      { status: 501 },
    );
  }
}

export function createAgentEngine({ mode = process.env.VANTAGE_AGENT_ENGINE ?? 'deterministic' } = {}) {
  if (mode === 'claude') {
    return new ClaudeAgentEngine();
  }
  return new DeterministicAgentEngine();
}

export function normalizeAgentRequest(input, repository) {
  if (!input || typeof input !== 'object' || Array.isArray(input)) {
    throw new BadRequestError('Request body must be a JSON object.');
  }

  const marketId = requireRequestString(input.marketId, 'marketId');
  if (!repository.marketsById.has(marketId)) {
    throw new BadRequestError(`Unknown market "${marketId}".`);
  }

  const intent = requireRequestString(input.intent, 'intent');
  if (!INTENTS.has(intent)) {
    throw new BadRequestError(`Unsupported intent "${intent}".`, { supportedIntents: Array.from(INTENTS) });
  }

  const context = normalizeContext(input.context);
  const activeLayers = normalizeStringArray(input.activeLayers ?? [], 'activeLayers');
  for (const layerId of activeLayers) {
    if (!repository.seriesById.has(layerId)) {
      throw new BadRequestError(`Unknown active layer series "${layerId}".`);
    }
  }

  validateContextRefs(context, repository);

  const baseSeries = repository.getRequiredProbabilitySeries(marketId);
  const window = normalizeWindow(context.window ?? input.window);
  if (window && Array.isArray(baseSeries.points) && baseSeries.points.length > 0) {
    if (window.endIndex >= baseSeries.points.length) {
      throw new BadRequestError(`Window end index ${window.endIndex} is outside series "${baseSeries.id}".`);
    }
  }

  return {
    marketId,
    intent,
    question: typeof input.question === 'string' ? input.question : '',
    activeLayers,
    context,
    window,
    baseSeries,
  };
}

function buildDeterministicSpec(request, repository) {
  if (request.intent === 'explain_move') {
    return buildExplainMoveSpec(request, repository);
  }
  if (request.intent === 'overlay') {
    return buildOverlaySpec(request, repository);
  }
  return buildAnalogsSpec(request, repository);
}

function buildExplainMoveSpec(request, repository) {
  const market = repository.market(request.marketId);
  const evidenceEvents = selectEvidenceEvents(request, repository);
  const evidence = evidenceEvents.map((event) => ({
    label: event.label ?? event.id,
    ref: `event:${event.id}`,
  }));
  const eventClause =
    evidenceEvents.length > 0
      ? ` It is anchored to ${joinLabels(evidenceEvents.map((event) => event.label ?? event.id))}.`
      : ' No matching event annotation is available for that window.';
  const direction = describeWindowDirection(request.baseSeries, request.window);

  return {
    dashboardTitle: `${market.title ?? market.id} move`,
    baseMarketId: request.marketId,
    components: [
      {
        type: 'agentNarrative',
        text: `The selected window shows the recorded probability trace ${direction}.${eventClause}`,
        confidence: evidenceEvents.length > 0 ? 'medium' : 'low',
        caveat: 'This is an event-timed explanation from the bundled seed data, not proof that the event caused the move.',
        evidence,
      },
    ],
  };
}

function buildOverlaySpec(request, repository) {
  const market = repository.market(request.marketId);
  const marketName = trimTrailingPunctuation(market.title ?? market.id);
  const overlayIds = resolveOverlayIds(request, repository);
  const annotations = selectEvidenceEvents(request, repository).map((event) => event.id);
  const overlayNames = overlayIds.map((id) => seriesLabel(repository.seriesEntry(id)));

  return {
    dashboardTitle: `${market.title ?? market.id} overlay`,
    baseMarketId: request.marketId,
    components: [
      {
        type: 'normalizedOverlay',
        baseSeriesId: request.baseSeries.id,
        overlayIds,
        normalization: request.context.normalization ?? DEFAULT_NORMALIZATION,
        annotations,
      },
      {
        type: 'agentNarrative',
        text: `${joinLabels(overlayNames)} is added as a seeded comparison layer beside ${marketName}. Read the shared movement as context rather than a causal claim.`,
        confidence: 'medium',
        caveat: 'The overlay is normalized by the client; this backend only selects validated seed series and event annotations.',
        evidence: annotations.map((eventId) => {
          const event = repository.event(eventId);
          return { label: event.label ?? event.id, ref: `event:${event.id}` };
        }),
      },
    ],
  };
}

function buildAnalogsSpec(request, repository) {
  const market = repository.market(request.marketId);
  const marketName = trimTrailingPunctuation(market.title ?? market.id);
  const analogs = repository.analogsForMarket(request.marketId);
  const marketIds = analogs.map((analog) => analog.targetMarketId);

  return {
    dashboardTitle: `${market.title ?? market.id} analogs`,
    baseMarketId: request.marketId,
    components: [
      {
        type: 'similarResolved',
        marketIds,
      },
      {
        type: 'agentNarrative',
        text: `These resolved markets are the curated analog set for ${marketName}. Treat the pattern match as a comparison prompt rather than a forecast.`,
        confidence: marketIds.length > 0 ? 'medium' : 'low',
        caveat: 'The analog set is hand curated for the prototype and is not a statistical similarity score.',
        evidence: marketIds.map((id) => {
          const analogMarket = repository.market(id);
          return { label: analogMarket.title ?? analogMarket.id, ref: `market:${id}` };
        }),
      },
    ],
  };
}

function resolveOverlayIds(request, repository) {
  const explicitIds = normalizeStringArray(request.context.overlayIds ?? [], 'context.overlayIds');
  if (explicitIds.length > 0) {
    return uniqueOverlayIds(explicitIds, request, repository);
  }

  const candidates = overlayCandidatesForMarket(request, repository);
  const questionMatch = matchOverlayCandidate(request.question, candidates);
  if (questionMatch) {
    return [questionMatch.id];
  }

  const available = candidates.find((candidate) => !request.activeLayers.includes(candidate.id)) ?? candidates[0];
  if (available) {
    return [available.id];
  }

  const market = repository.market(request.marketId);
  throw new BadRequestError(
    `No overlay series is available for "${market.title ?? market.id}". Add an event.seriesIds external series or analog entry in the seed data, or use the analogs intent.`,
  );
}

function overlayCandidatesForMarket(request, repository) {
  const candidates = [];
  const seen = new Set([request.baseSeries.id]);

  function addSeries(series) {
    if (!series || seen.has(series.id)) {
      return;
    }
    seen.add(series.id);
    candidates.push(series);
  }

  for (const event of repository.eventsForMarket(request.marketId)) {
    for (const seriesId of normalizeStringArray(event.seriesIds ?? [], `event(${event.id}).seriesIds`)) {
      addSeries(repository.seriesEntry(seriesId));
    }
  }

  for (const analog of repository.analogsForMarket(request.marketId)) {
    try {
      addSeries(repository.getRequiredProbabilitySeries(analog.targetMarketId));
    } catch {
      // Seed validation ensures the market exists; if it has no probability
      // trace, it is not usable as an overlay comparison.
    }
  }

  return candidates;
}

function matchOverlayCandidate(question, candidates) {
  const ignored = new Set([
    'compare',
    'comparison',
    'data',
    'latest',
    'market',
    'move',
    'odds',
    'overlay',
    'series',
    'show',
  ]);
  const words = String(question ?? '')
    .toLowerCase()
    .split(/[^a-z0-9]+/)
    .filter((word) => word.length >= 3 && !ignored.has(word));
  if (words.length === 0) {
    return null;
  }

  return candidates.find((candidate) => {
    const haystack = `${candidate.id} ${candidate.label ?? ''} ${candidate.title ?? ''} ${candidate.source ?? ''}`.toLowerCase();
    return words.some((word) => haystack.includes(word));
  });
}

function uniqueOverlayIds(ids, request, repository) {
  const result = [];
  const seen = new Set();
  for (const id of ids) {
    if (!repository.seriesById.has(id)) {
      throw new BadRequestError(`Unknown overlay series "${id}".`);
    }
    if (id === request.baseSeries.id) {
      throw new BadRequestError(`Overlay series "${id}" is already the base probability series.`);
    }
    if (!seen.has(id)) {
      seen.add(id);
      result.push(id);
    }
  }
  if (result.length === 0) {
    throw new BadRequestError('Overlay intent requires at least one overlay series.');
  }
  return result;
}

function seriesLabel(series) {
  return series?.label ?? series?.title ?? series?.id ?? 'selected series';
}

function trimTrailingPunctuation(value) {
  return String(value).replace(/[.!?]+$/u, '');
}

function selectEvidenceEvents(request, repository) {
  const explicitEventIds = normalizeStringArray(request.context.eventIds ?? request.context.annotations ?? [], 'context.eventIds');
  if (explicitEventIds.length > 0) {
    return explicitEventIds.map((id) => repository.event(id));
  }

  const events = repository.eventsForMarket(request.marketId);
  if (!request.window) {
    return events.slice(0, 1);
  }

  const matching = events.filter((event) => eventFallsInWindow(event, request.window, request.baseSeries));
  return (matching.length > 0 ? matching : events).slice(0, 2);
}

function eventFallsInWindow(event, window, series) {
  const eventIndex = Number(event.index ?? event.pointIndex ?? event.seriesIndex);
  if (Number.isInteger(eventIndex)) {
    return eventIndex >= window.startIndex && eventIndex <= window.endIndex;
  }

  const points = Array.isArray(series.points) ? series.points : [];
  const startPoint = points[window.startIndex];
  const endPoint = points[window.endIndex];
  const startTime = pointTimeMs(startPoint);
  const endTime = pointTimeMs(endPoint);
  const eventTime = pointTimeMs(event);
  if ([startTime, endTime, eventTime].some((value) => value === null)) {
    return false;
  }
  return eventTime >= Math.min(startTime, endTime) && eventTime <= Math.max(startTime, endTime);
}

function describeWindowDirection(series, window) {
  const points = Array.isArray(series.points) ? series.points : [];
  if (!window || points.length === 0) {
    return 'as recorded';
  }
  const start = numericPointValue(points[window.startIndex]);
  const end = numericPointValue(points[window.endIndex]);
  if (start === null || end === null || start === end) {
    return 'mostly flat';
  }
  return end > start ? 'moving higher' : 'moving lower';
}

function numericPointValue(point) {
  if (!point || typeof point !== 'object') {
    return null;
  }
  for (const key of ['probability', 'prob', 'value', 'close', 'price', 'y']) {
    if (typeof point[key] === 'number' && Number.isFinite(point[key])) {
      return point[key];
    }
  }
  return null;
}

function pointTimeMs(value) {
  if (!value || typeof value !== 'object') {
    return null;
  }
  const raw = value.ts ?? value.timestamp ?? value.date ?? value.time;
  if (!raw) {
    return null;
  }
  const time = new Date(raw).getTime();
  return Number.isFinite(time) ? time : null;
}

function validateContextRefs(context, repository) {
  if (context.normalization !== undefined && !NORMALIZATION_VALUES.has(context.normalization)) {
    throw new BadRequestError('context.normalization must be "zScore" or "percentChange".');
  }

  for (const key of ['seriesIds', 'overlayIds']) {
    for (const id of normalizeStringArray(context[key] ?? [], `context.${key}`)) {
      if (!repository.seriesById.has(id)) {
        throw new BadRequestError(`Unknown series "${id}" in context.${key}.`);
      }
    }
  }

  for (const key of ['eventIds', 'annotations']) {
    for (const id of normalizeStringArray(context[key] ?? [], `context.${key}`)) {
      if (!repository.eventsById.has(id)) {
        throw new BadRequestError(`Unknown event "${id}" in context.${key}.`);
      }
    }
  }

  for (const ref of normalizeStringArray(context.evidenceRefs ?? [], 'context.evidenceRefs')) {
    if (!repository.hasEvidenceRef(ref)) {
      throw new BadRequestError(`Unknown evidence ref "${ref}" in context.evidenceRefs.`);
    }
  }
}

function normalizeContext(value) {
  if (value === undefined || value === null) {
    return {};
  }
  if (!value || typeof value !== 'object' || Array.isArray(value)) {
    throw new BadRequestError('context must be an object when provided.');
  }
  return value;
}

function normalizeWindow(value) {
  if (value === undefined || value === null) {
    return null;
  }

  let startIndex;
  let endIndex;
  if (Array.isArray(value) && value.length === 2) {
    [startIndex, endIndex] = value;
  } else if (value && typeof value === 'object') {
    startIndex = value.startIndex ?? value.start;
    endIndex = value.endIndex ?? value.end;
  } else {
    throw new BadRequestError('window must be [startIndex, endIndex] or an object with start/end indexes.');
  }

  if (!Number.isInteger(startIndex) || !Number.isInteger(endIndex) || startIndex < 0 || endIndex < 0) {
    throw new BadRequestError('window indexes must be non-negative integers.');
  }

  return {
    startIndex: Math.min(startIndex, endIndex),
    endIndex: Math.max(startIndex, endIndex),
  };
}

function normalizeStringArray(value, label) {
  if (value === undefined || value === null) {
    return [];
  }
  if (!Array.isArray(value)) {
    throw new BadRequestError(`${label} must be an array.`);
  }
  for (const [index, entry] of value.entries()) {
    if (typeof entry !== 'string' || entry.length === 0) {
      throw new BadRequestError(`${label}[${index}] must be a non-empty string.`);
    }
  }
  return value;
}

function requireRequestString(value, label) {
  if (typeof value !== 'string' || value.length === 0) {
    throw new BadRequestError(`${label} must be a non-empty string.`);
  }
  return value;
}

function joinLabels(labels) {
  if (labels.length === 0) {
    return '';
  }
  if (labels.length === 1) {
    return labels[0];
  }
  return `${labels.slice(0, -1).join(', ')} and ${labels.at(-1)}`;
}
