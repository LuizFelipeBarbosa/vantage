import { readFile } from 'node:fs/promises';
import path from 'node:path';

import { SeedDataError } from './errors.js';

const REQUIRED_FILES = ['markets.json', 'series.json', 'events.json', 'analogs.json'];

// AgentRepository contract for P0.5 and the future live-data repository:
// marketsById, seriesById, eventsById maps; market(), seriesEntry(), event();
// eventsForMarket(), analogsForMarket(), getRequiredProbabilitySeries();
// hasEvidenceRef(); containsNumberToken().
export class SeedRepository {
  constructor({ assetsDir, markets, series, events, analogs, raw }) {
    this.assetsDir = assetsDir;
    this.markets = markets;
    this.series = series;
    this.events = events;
    this.analogs = analogs;
    this.raw = raw;

    this.marketsById = buildUniqueMap(markets, 'market');
    this.seriesById = buildUniqueMap(series, 'series');
    this.eventsById = buildUniqueMap(events, 'event');
    this.eventsByMarketId = groupBy(events, (event) => event.marketId);
    this.analogsByMarketId = groupBy(analogs, (analog) => analog.marketId);
    this.allowedNumberTokens = collectAllowedNumberTokens(raw);

    validateSeedReferences(this);
  }

  static async load({ assetsDir = path.resolve(process.cwd(), '../assets') } = {}) {
    const rawEntries = await Promise.all(
      REQUIRED_FILES.map(async (fileName) => [fileName, await readJson(path.join(assetsDir, fileName))]),
    );
    const raw = Object.fromEntries(rawEntries);

    return new SeedRepository({
      assetsDir,
      raw,
      markets: normalizeMarkets(raw['markets.json']),
      series: normalizeSeries(raw['series.json']),
      events: normalizeEvents(raw['events.json']),
      analogs: normalizeAnalogs(raw['analogs.json']),
    });
  }

  summary() {
    return {
      assetsDir: this.assetsDir,
      markets: this.markets.length,
      series: this.series.length,
      events: this.events.length,
      analogs: this.analogs.length,
    };
  }

  market(id) {
    return this.marketsById.get(id);
  }

  seriesEntry(id) {
    return this.seriesById.get(id);
  }

  event(id) {
    return this.eventsById.get(id);
  }

  eventsForMarket(marketId) {
    return this.eventsByMarketId.get(marketId) ?? [];
  }

  analogsForMarket(marketId) {
    return this.analogsByMarketId.get(marketId) ?? [];
  }

  getRequiredProbabilitySeries(marketId) {
    const conventionalId = `${marketId}:prob`;
    const conventional = this.seriesEntry(conventionalId);
    if (conventional) {
      return conventional;
    }

    const inferred = this.series.find((entry) => {
      if (entry.marketId !== marketId) {
        return false;
      }
      const typeText = String(entry.type ?? entry.kind ?? entry.metric ?? entry.id).toLowerCase();
      return typeText.includes('prob');
    });
    if (inferred) {
      return inferred;
    }

    throw new SeedDataError(`Missing probability series for market "${marketId}".`, {
      expectedSeriesId: conventionalId,
    });
  }

  hasEvidenceRef(ref) {
    const parsed = parseEvidenceRef(ref);
    if (!parsed) {
      return false;
    }
    if (parsed.kind === 'event') {
      return this.eventsById.has(parsed.id);
    }
    if (parsed.kind === 'market') {
      return this.marketsById.has(parsed.id);
    }
    if (parsed.kind === 'series') {
      return this.seriesById.has(parsed.id);
    }
    return false;
  }

  containsNumberToken(token) {
    return this.allowedNumberTokens.has(normalizeNumberToken(token));
  }
}

export function parseEvidenceRef(ref) {
  if (typeof ref !== 'string') {
    return null;
  }
  const separatorIndex = ref.indexOf(':');
  if (separatorIndex <= 0 || separatorIndex === ref.length - 1) {
    return null;
  }
  return {
    kind: ref.slice(0, separatorIndex),
    id: ref.slice(separatorIndex + 1),
  };
}

export function extractNumberTokens(text) {
  if (typeof text !== 'string') {
    return [];
  }
  return text.match(/[-+]?\d+(?:\.\d+)?%?/g) ?? [];
}

function normalizeMarkets(raw) {
  return normalizeEntityCollection(raw, 'markets').map((item) => {
    const id = requiredString(item.id, 'market.id');
    return { ...item, id };
  });
}

function normalizeSeries(raw) {
  return normalizeEntityCollection(raw, 'series').map((item) => {
    const id = requiredString(item.id, 'series.id');
    const inferredMarketId = id.endsWith(':prob') ? id.slice(0, -':prob'.length) : undefined;
    return { ...item, id, marketId: item.marketId ?? inferredMarketId };
  });
}

function normalizeEvents(raw) {
  if (Array.isArray(raw) || Array.isArray(raw?.events)) {
    return normalizeEntityCollection(raw, 'events').map(normalizeEvent);
  }
  if (!raw || typeof raw !== 'object') {
    throw new SeedDataError('events.json must contain an array, an events array, or a market-id map.');
  }

  const events = [];
  for (const [key, value] of Object.entries(raw)) {
    if (Array.isArray(value)) {
      for (const item of value) {
        events.push(normalizeEvent({ ...item, marketId: item.marketId ?? key }));
      }
      continue;
    }
    if (value && typeof value === 'object' && Array.isArray(value.events)) {
      for (const item of value.events) {
        events.push(normalizeEvent({ ...item, marketId: item.marketId ?? value.marketId ?? key }));
      }
      continue;
    }
    if (value && typeof value === 'object') {
      events.push(normalizeEvent({ ...value, id: value.id ?? key }));
    }
  }
  return events;
}

function normalizeEvent(item) {
  return {
    ...item,
    id: requiredString(item.id, 'event.id'),
    marketId: requiredString(item.marketId, `event(${item.id}).marketId`),
  };
}

function normalizeAnalogs(raw) {
  const analogs = [];
  if (Array.isArray(raw)) {
    for (const record of raw) {
      analogs.push(...normalizeAnalogRecord(record));
    }
    return analogs;
  }
  if (Array.isArray(raw?.analogs)) {
    for (const record of raw.analogs) {
      analogs.push(...normalizeAnalogRecord(record));
    }
    return analogs;
  }
  if (!raw || typeof raw !== 'object') {
    throw new SeedDataError('analogs.json must contain an array, an analogs array, or a market-id map.');
  }

  for (const [marketId, value] of Object.entries(raw)) {
    const entries = Array.isArray(value) ? value : value?.analogs;
    if (Array.isArray(entries)) {
      for (const entry of entries) {
        analogs.push(normalizeAnalogEntry(marketId, entry));
      }
      continue;
    }
    analogs.push(normalizeAnalogEntry(marketId, value));
  }
  return analogs;
}

function normalizeAnalogRecord(record) {
  if (!record || typeof record !== 'object') {
    throw new SeedDataError('Analog records must be objects.');
  }
  const marketId = requiredString(record.marketId ?? record.baseMarketId, 'analog.marketId');
  const entries = record.analogs ?? record.matches ?? record.marketIds;
  if (!Array.isArray(entries)) {
    return [
      normalizeAnalogEntry(
        marketId,
        record.targetMarketId ?? record.analogMarketId ?? record.target ?? record.ref,
      ),
    ];
  }
  return entries.map((entry) => normalizeAnalogEntry(marketId, entry));
}

function normalizeAnalogEntry(marketId, entry) {
  if (typeof entry === 'string') {
    return { marketId, targetMarketId: entry };
  }
  if (!entry || typeof entry !== 'object') {
    throw new SeedDataError(`Analog entry for "${marketId}" must be a string or object.`);
  }
  return {
    ...entry,
    marketId,
    targetMarketId: requiredString(
      entry.targetMarketId ?? entry.analogMarketId ?? entry.marketId ?? entry.id ?? entry.ref,
      `analog(${marketId}).targetMarketId`,
    ),
  };
}

function normalizeEntityCollection(raw, arrayKey) {
  if (Array.isArray(raw)) {
    return raw;
  }
  if (Array.isArray(raw?.[arrayKey])) {
    return raw[arrayKey];
  }
  if (raw?.[arrayKey] && typeof raw[arrayKey] === 'object') {
    return normalizeEntityCollection(raw[arrayKey], arrayKey);
  }
  if (!raw || typeof raw !== 'object') {
    throw new SeedDataError(`${arrayKey}.json must contain an array or object map.`);
  }

  return Object.entries(raw)
    .filter(([, value]) => value && typeof value === 'object' && !Array.isArray(value))
    .map(([id, value]) => ({ ...value, id: value.id ?? id }));
}

function buildUniqueMap(items, label) {
  const byId = new Map();
  for (const item of items) {
    if (byId.has(item.id)) {
      throw new SeedDataError(`Duplicate ${label} id "${item.id}".`);
    }
    byId.set(item.id, item);
  }
  return byId;
}

function groupBy(items, keyFn) {
  const groups = new Map();
  for (const item of items) {
    const key = keyFn(item);
    if (!groups.has(key)) {
      groups.set(key, []);
    }
    groups.get(key).push(item);
  }
  return groups;
}

function validateSeedReferences(repository) {
  for (const series of repository.series) {
    if (series.marketId && series.id.includes(':') && !repository.marketsById.has(series.marketId)) {
      throw new SeedDataError(`Series "${series.id}" references unknown market "${series.marketId}".`);
    }
  }

  for (const event of repository.events) {
    if (!repository.marketsById.has(event.marketId)) {
      throw new SeedDataError(`Event "${event.id}" references unknown market "${event.marketId}".`);
    }
  }

  for (const analog of repository.analogs) {
    if (!repository.marketsById.has(analog.marketId)) {
      throw new SeedDataError(`Analog list references unknown base market "${analog.marketId}".`);
    }
    if (!repository.marketsById.has(analog.targetMarketId)) {
      throw new SeedDataError(
        `Analog for "${analog.marketId}" references unknown market "${analog.targetMarketId}".`,
      );
    }
  }
}

async function readJson(filePath) {
  try {
    return JSON.parse(await readFile(filePath, 'utf8'));
  } catch (error) {
    if (error.code === 'ENOENT') {
      throw new SeedDataError(`Missing seed file: ${filePath}`);
    }
    if (error instanceof SyntaxError) {
      throw new SeedDataError(`Invalid JSON in seed file: ${filePath}`, { cause: error.message });
    }
    throw error;
  }
}

function requiredString(value, label) {
  if (typeof value !== 'string' || value.length === 0) {
    throw new SeedDataError(`Expected ${label} to be a non-empty string.`);
  }
  return value;
}

function collectAllowedNumberTokens(raw) {
  const tokens = new Set();
  visit(raw);
  return tokens;

  function visit(value) {
    if (typeof value === 'number' && Number.isFinite(value)) {
      addNumberToken(value);
      return;
    }
    if (typeof value === 'string') {
      for (const token of extractNumberTokens(value)) {
        addNumberToken(token);
      }
      return;
    }
    if (Array.isArray(value)) {
      for (const entry of value) {
        visit(entry);
      }
      return;
    }
    if (value && typeof value === 'object') {
      for (const entry of Object.values(value)) {
        visit(entry);
      }
    }
  }

  function addNumberToken(token) {
    const normalized = normalizeNumberToken(token);
    if (normalized) {
      tokens.add(normalized);
    }
  }
}

function normalizeNumberToken(token) {
  const withoutPercent = String(token).trim().replace(/%$/, '');
  if (withoutPercent.length === 0) {
    return '';
  }
  const numeric = Number(withoutPercent);
  if (Number.isFinite(numeric)) {
    return String(numeric);
  }
  return withoutPercent.replace(/^\+/, '');
}
