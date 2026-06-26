import { SpecValidationError } from './errors.js';
import { extractNumberTokens } from './seed-repository.js';

const CONFIDENCE_VALUES = new Set(['low', 'medium', 'high']);
const NORMALIZATION_VALUES = new Set(['zScore', 'percentChange']);

export function validateDashboardSpec(spec, repository) {
  assertPlainObject(spec, 'DashboardSpec');
  assertKnownMarket(spec.baseMarketId, repository, 'baseMarketId');
  assertString(spec.dashboardTitle, 'dashboardTitle');
  assertNoUnsupportedNumbers(spec.dashboardTitle, repository, 'dashboardTitle');

  if (!Array.isArray(spec.components)) {
    throw new SpecValidationError('DashboardSpec.components must be an array.');
  }

  for (const [index, component] of spec.components.entries()) {
    validateComponent(component, repository, `components[${index}]`);
  }

  return spec;
}

function validateComponent(component, repository, path) {
  assertPlainObject(component, path);
  assertString(component.type, `${path}.type`);

  switch (component.type) {
    case 'marketHero':
      assertKnownMarket(component.marketId, repository, `${path}.marketId`);
      return;
    case 'probabilityTimeline':
      assertKnownSeries(component.seriesId, repository, `${path}.seriesId`);
      validateEventIdList(component.annotations ?? [], repository, `${path}.annotations`);
      return;
    case 'normalizedOverlay':
      assertKnownSeries(component.baseSeriesId, repository, `${path}.baseSeriesId`);
      validateSeriesIdList(component.overlayIds, repository, `${path}.overlayIds`);
      if (!NORMALIZATION_VALUES.has(component.normalization)) {
        throw new SpecValidationError(
          `${path}.normalization must be one of: ${Array.from(NORMALIZATION_VALUES).join(', ')}.`,
        );
      }
      validateEventIdList(component.annotations ?? [], repository, `${path}.annotations`);
      return;
    case 'agentNarrative':
      validateAgentNarrative(component, repository, path);
      return;
    case 'similarResolved':
      validateMarketIdList(component.marketIds, repository, `${path}.marketIds`);
      return;
    default:
      throw new SpecValidationError(`Unknown component type "${component.type}" at ${path}.`);
  }
}

function validateAgentNarrative(component, repository, path) {
  assertString(component.text, `${path}.text`);
  assertNoUnsupportedNumbers(component.text, repository, `${path}.text`);

  if (!CONFIDENCE_VALUES.has(component.confidence)) {
    throw new SpecValidationError(`${path}.confidence must be low, medium, or high.`);
  }
  assertString(component.caveat, `${path}.caveat`);
  assertNoUnsupportedNumbers(component.caveat, repository, `${path}.caveat`);

  const evidence = component.evidence ?? [];
  if (!Array.isArray(evidence)) {
    throw new SpecValidationError(`${path}.evidence must be an array.`);
  }
  for (const [index, item] of evidence.entries()) {
    const itemPath = `${path}.evidence[${index}]`;
    assertPlainObject(item, itemPath);
    assertString(item.label, `${itemPath}.label`);
    assertNoUnsupportedNumbers(item.label, repository, `${itemPath}.label`);
    assertString(item.ref, `${itemPath}.ref`);
    if (!repository.hasEvidenceRef(item.ref)) {
      throw new SpecValidationError(`${itemPath}.ref points to unknown evidence ref "${item.ref}".`);
    }
  }
}

function validateMarketIdList(value, repository, path) {
  if (!Array.isArray(value)) {
    throw new SpecValidationError(`${path} must be an array.`);
  }
  for (const [index, id] of value.entries()) {
    assertKnownMarket(id, repository, `${path}[${index}]`);
  }
}

function validateSeriesIdList(value, repository, path) {
  if (!Array.isArray(value) || value.length === 0) {
    throw new SpecValidationError(`${path} must be a non-empty array.`);
  }
  for (const [index, id] of value.entries()) {
    assertKnownSeries(id, repository, `${path}[${index}]`);
  }
}

function validateEventIdList(value, repository, path) {
  if (!Array.isArray(value)) {
    throw new SpecValidationError(`${path} must be an array.`);
  }
  for (const [index, id] of value.entries()) {
    assertString(id, `${path}[${index}]`);
    if (!repository.eventsById.has(id)) {
      throw new SpecValidationError(`${path}[${index}] references unknown event "${id}".`);
    }
  }
}

function assertKnownMarket(id, repository, path) {
  assertString(id, path);
  if (!repository.marketsById.has(id)) {
    throw new SpecValidationError(`${path} references unknown market "${id}".`);
  }
}

function assertKnownSeries(id, repository, path) {
  assertString(id, path);
  if (!repository.seriesById.has(id)) {
    throw new SpecValidationError(`${path} references unknown series "${id}".`);
  }
}

function assertString(value, path) {
  if (typeof value !== 'string' || value.length === 0) {
    throw new SpecValidationError(`${path} must be a non-empty string.`);
  }
}

function assertPlainObject(value, path) {
  if (!value || typeof value !== 'object' || Array.isArray(value)) {
    throw new SpecValidationError(`${path} must be an object.`);
  }
}

function assertNoUnsupportedNumbers(text, repository, path) {
  for (const token of extractNumberTokens(text)) {
    if (!repository.containsNumberToken(token)) {
      throw new SpecValidationError(`${path} contains numeric token "${token}" that is absent from seed data.`);
    }
  }
}
