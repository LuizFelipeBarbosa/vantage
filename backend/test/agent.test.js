import assert from 'node:assert/strict';
import { mkdtemp, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import path from 'node:path';
import test from 'node:test';

import { DeterministicAgentEngine } from '../src/agent-engine.js';
import { validateDashboardSpec } from '../src/dashboard-validator.js';
import { createAgentServer } from '../src/server.js';
import { SeedRepository } from '../src/seed-repository.js';

test('explain_move returns a validated evidence-tied narrative', async () => {
  const repository = await loadFixtureRepository();
  const engine = new DeterministicAgentEngine();

  const spec = await engine.buildSpec(
    {
      marketId: 'fed-cut-sep',
      intent: 'explain_move',
      question: 'What happened here?',
      activeLayers: ['fed-cut-sep:prob'],
      context: { window: [0, 1] },
    },
    repository,
  );

  assert.equal(spec.baseMarketId, 'fed-cut-sep');
  assert.equal(spec.components[0].type, 'agentNarrative');
  assert.equal(spec.components[0].confidence, 'medium');
  assert.equal(spec.components[0].evidence[0].ref, 'event:jobs_report');
  validateDashboardSpec(spec, repository);
});

test('overlay intent returns WTI normalizedOverlay plus narrative', async () => {
  const repository = await loadFixtureRepository();
  const engine = new DeterministicAgentEngine();

  const spec = await engine.buildSpec(
    {
      marketId: 'fed-cut-sep',
      intent: 'overlay',
      question: 'Overlay WTI crude',
    },
    repository,
  );

  assert.equal(spec.components[0].type, 'normalizedOverlay');
  assert.equal(spec.components[0].baseSeriesId, 'fed-cut-sep:prob');
  assert.deepEqual(spec.components[0].overlayIds, ['wti_crude']);
  assert.equal(spec.components[1].type, 'agentNarrative');
  validateDashboardSpec(spec, repository);
});

test('analogs intent returns curated resolved markets', async () => {
  const repository = await loadFixtureRepository();
  const engine = new DeterministicAgentEngine();

  const spec = await engine.buildSpec(
    {
      marketId: 'fed-cut-sep',
      intent: 'analogs',
      question: 'Show similar resolved markets',
    },
    repository,
  );

  assert.equal(spec.components[0].type, 'similarResolved');
  assert.deepEqual(spec.components[0].marketIds, ['jobs-analog', 'cpi-analog']);
  assert.equal(spec.components[1].evidence[0].ref, 'market:jobs-analog');
  validateDashboardSpec(spec, repository);
});

test('request validation rejects unknown series and evidence refs', async () => {
  const repository = await loadFixtureRepository();
  const engine = new DeterministicAgentEngine();

  await assert.rejects(
    () =>
      engine.buildSpec(
        {
          marketId: 'fed-cut-sep',
          intent: 'overlay',
          question: 'Overlay WTI crude',
          context: { overlayIds: ['missing_series'] },
        },
        repository,
      ),
    /Unknown series/,
  );

  await assert.rejects(
    () =>
      engine.buildSpec(
        {
          marketId: 'fed-cut-sep',
          intent: 'explain_move',
          context: { evidenceRefs: ['event:missing_event'] },
        },
        repository,
      ),
    /Unknown evidence ref/,
  );

  await assert.rejects(
    () =>
      engine.buildSpec(
        {
          marketId: 'fed-cut-sep',
          intent: 'overlay',
          question: 'Overlay WTI crude',
          context: { normalization: 'raw' },
        },
        repository,
      ),
    /normalization/,
  );
});

test('dashboard validation rejects numeric narrative claims absent from seed data', async () => {
  const repository = await loadFixtureRepository();

  assert.throws(
    () =>
      validateDashboardSpec(
        {
          dashboardTitle: 'Fed cut in September move',
          baseMarketId: 'fed-cut-sep',
          components: [
            {
              type: 'agentNarrative',
              text: 'The market moved 999 points.',
              confidence: 'low',
              caveat: 'This caveat has no invented numbers.',
              evidence: [],
            },
          ],
        },
        repository,
      ),
    /999/,
  );
});

test('HTTP /agent returns DashboardSpec JSON', async () => {
  const repository = await loadFixtureRepository();
  const server = createAgentServer({ repository, engine: new DeterministicAgentEngine() });
  await new Promise((resolve) => server.listen(0, resolve));

  try {
    const { port } = server.address();
    const response = await fetch(`http://127.0.0.1:${port}/agent`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        marketId: 'fed-cut-sep',
        intent: 'overlay',
        question: 'Overlay WTI crude',
      }),
    });

    assert.equal(response.status, 200);
    const spec = await response.json();
    assert.equal(spec.components[0].type, 'normalizedOverlay');
  } finally {
    await new Promise((resolve) => server.close(resolve));
  }
});

async function loadFixtureRepository() {
  return SeedRepository.load({ assetsDir: await writeFixtureAssets() });
}

async function writeFixtureAssets() {
  const dir = await mkdtemp(path.join(tmpdir(), 'vantage-assets-'));
  await writeJson(path.join(dir, 'markets.json'), {
    markets: [
      { id: 'fed-cut-sep', title: 'Fed cut in September', status: 'resolved', resolution: 'YES' },
      { id: 'jobs-analog', title: 'Resolved jobs market', status: 'resolved', resolution: 'YES' },
      { id: 'cpi-analog', title: 'Resolved CPI market', status: 'resolved', resolution: 'NO' },
    ],
  });
  await writeJson(path.join(dir, 'series.json'), {
    series: [
      {
        id: 'fed-cut-sep:prob',
        marketId: 'fed-cut-sep',
        points: [
          { ts: '2024-09-01', probability: 42 },
          { ts: '2024-09-02', probability: 58 },
          { ts: '2024-09-03', probability: 55 },
        ],
      },
      {
        id: 'wti_crude',
        title: 'WTI crude',
        points: [
          { ts: '2024-09-01', value: 74.2 },
          { ts: '2024-09-02', value: 73.8 },
          { ts: '2024-09-03', value: 72.9 },
        ],
      },
    ],
  });
  await writeJson(path.join(dir, 'events.json'), {
    events: [
      {
        id: 'jobs_report',
        marketId: 'fed-cut-sep',
        ts: '2024-09-02',
        label: 'Jobs report',
        description: 'Curated jobs event',
        sourceUrl: 'https://example.com/jobs',
      },
    ],
  });
  await writeJson(path.join(dir, 'analogs.json'), {
    'fed-cut-sep': [
      { marketId: 'jobs-analog', pattern: 'Late macro swing' },
      { marketId: 'cpi-analog', pattern: 'Event-led reversal' },
    ],
  });
  return dir;
}

async function writeJson(filePath, value) {
  await writeFile(filePath, `${JSON.stringify(value, null, 2)}\n`);
}
