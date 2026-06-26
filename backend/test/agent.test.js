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

test('overlay intent chooses an event-linked external series', async () => {
  const repository = await loadFixtureRepository();
  const engine = new DeterministicAgentEngine();

  const spec = await engine.buildSpec(
    {
      marketId: 'fed-cut-sep',
      intent: 'overlay',
      question: 'Overlay a relevant comparison',
    },
    repository,
  );

  assert.equal(spec.components[0].type, 'normalizedOverlay');
  assert.equal(spec.components[0].baseSeriesId, 'fed-cut-sep:prob');
  assert.deepEqual(spec.components[0].overlayIds, ['wti_crude']);
  assert.equal(spec.components[1].type, 'agentNarrative');
  validateDashboardSpec(spec, repository);
});

test('overlay intent falls back to analog probability comparisons', async () => {
  const repository = await loadFixtureRepository();
  const engine = new DeterministicAgentEngine();

  const spec = await engine.buildSpec(
    {
      marketId: 'biden-nominee',
      intent: 'overlay',
      question: 'Overlay jobs comparison',
    },
    repository,
  );

  assert.equal(spec.components[0].type, 'normalizedOverlay');
  assert.equal(spec.components[0].baseSeriesId, 'biden-nominee:prob');
  assert.deepEqual(spec.components[0].overlayIds, ['jobs-analog:prob']);
  assert.match(spec.components[1].text, /Resolved jobs odds/);
  validateDashboardSpec(spec, repository);
});

test('overlay intent rejects markets with no seeded overlay candidate', async () => {
  const repository = await loadFixtureRepository();
  const engine = new DeterministicAgentEngine();

  await assert.rejects(
    () =>
      engine.buildSpec(
        {
          marketId: 'empty-market',
          intent: 'overlay',
          question: 'Overlay a comparison',
        },
        repository,
      ),
    /No overlay series is available/,
  );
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

test('bundled seed markets produce valid multi-category agent specs', async () => {
  const repository = await SeedRepository.load();
  const engine = new DeterministicAgentEngine();

  const marketIds = [
    'fed-cut-sep-2024',
    'biden-nominee-2024',
    'btc-100k-2024',
    'wti-above-90-jun-2024',
    'fed-cut-jul-2026',
  ];

  for (const marketId of marketIds) {
    const explain = await engine.buildSpec(
      {
        marketId,
        intent: 'explain_move',
        question: 'Explain latest move',
      },
      repository,
    );
    assert.equal(explain.baseMarketId, marketId);
    assert.equal(explain.components[0].type, 'agentNarrative');
    validateDashboardSpec(explain, repository);

    const analogs = await engine.buildSpec(
      {
        marketId,
        intent: 'analogs',
        question: 'Show similar resolved markets',
      },
      repository,
    );
    assert.equal(analogs.components[0].type, 'similarResolved');
    validateDashboardSpec(analogs, repository);
  }

  const ratesOverlay = await engine.buildSpec(
    {
      marketId: 'fed-cut-sep-2024',
      intent: 'overlay',
      question: 'Overlay relevant series',
    },
    repository,
  );
  assert.deepEqual(ratesOverlay.components[0].overlayIds, ['wti_crude']);

  const politicsOverlay = await engine.buildSpec(
    {
      marketId: 'biden-nominee-2024',
      intent: 'overlay',
      question: 'Overlay bitcoin comparison',
    },
    repository,
  );
  assert.deepEqual(politicsOverlay.components[0].overlayIds, [
    'btc-100k-2024:prob',
  ]);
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

test('dashboard validation rejects unsafe component refs and missing caveats', async () => {
  const repository = await loadFixtureRepository();

  assert.throws(
    () =>
      validateDashboardSpec(
        {
          dashboardTitle: 'Fed cut in September move',
          baseMarketId: 'fed-cut-sep',
          components: [
            {
              type: 'normalizedOverlay',
              baseSeriesId: 'fed-cut-sep:prob',
              overlayIds: ['missing_series'],
              normalization: 'zScore',
              annotations: [],
            },
          ],
        },
        repository,
      ),
    /unknown series/i,
  );

  assert.throws(
    () =>
      validateDashboardSpec(
        {
          dashboardTitle: 'Fed cut in September move',
          baseMarketId: 'fed-cut-sep',
          components: [
            {
              type: 'normalizedOverlay',
              baseSeriesId: 'fed-cut-sep:prob',
              overlayIds: ['wti_crude'],
              normalization: 'zScore',
              annotations: ['missing_event'],
            },
          ],
        },
        repository,
      ),
    /unknown event/i,
  );

  assert.throws(
    () =>
      validateDashboardSpec(
        {
          dashboardTitle: 'Fed cut in September move',
          baseMarketId: 'fed-cut-sep',
          components: [
            {
              type: 'agentNarrative',
              text: 'The market moved as recorded.',
              confidence: 'low',
              evidence: [],
            },
          ],
        },
        repository,
      ),
    /caveat/,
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
      {
        id: 'fed-cut-sep',
        title: 'Fed cut in September',
        category: 'Rates',
        status: 'resolved',
        resolution: 'YES',
      },
      {
        id: 'biden-nominee',
        title: 'Biden nominee market',
        category: 'Politics',
        status: 'resolved',
        resolution: 'NO',
      },
      {
        id: 'jobs-analog',
        title: 'Resolved jobs market',
        category: 'Labor',
        status: 'resolved',
        resolution: 'YES',
      },
      {
        id: 'cpi-analog',
        title: 'Resolved CPI market',
        category: 'Rates',
        status: 'resolved',
        resolution: 'NO',
      },
      {
        id: 'empty-market',
        title: 'No overlay market',
        category: 'Other',
        status: 'resolved',
        resolution: 'YES',
      },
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
        id: 'biden-nominee:prob',
        marketId: 'biden-nominee',
        label: 'Biden nominee odds',
        points: [
          { ts: '2024-07-01', probability: 70 },
          { ts: '2024-07-02', probability: 56 },
          { ts: '2024-07-03', probability: 40 },
        ],
      },
      {
        id: 'jobs-analog:prob',
        marketId: 'jobs-analog',
        label: 'Resolved jobs odds',
        points: [
          { ts: '2024-09-01', probability: 30 },
          { ts: '2024-09-02', probability: 44 },
          { ts: '2024-09-03', probability: 80 },
        ],
      },
      {
        id: 'cpi-analog:prob',
        marketId: 'cpi-analog',
        label: 'Resolved CPI odds',
        points: [
          { ts: '2024-09-01', probability: 60 },
          { ts: '2024-09-02', probability: 52 },
          { ts: '2024-09-03', probability: 20 },
        ],
      },
      {
        id: 'empty-market:prob',
        marketId: 'empty-market',
        label: 'No overlay odds',
        points: [
          { ts: '2024-09-01', probability: 20 },
          { ts: '2024-09-02', probability: 24 },
          { ts: '2024-09-03', probability: 28 },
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
        seriesIds: ['fed-cut-sep:prob', 'wti_crude'],
      },
      {
        id: 'debate',
        marketId: 'biden-nominee',
        ts: '2024-07-02',
        label: 'Debate',
        description: 'Curated debate event',
        sourceUrl: 'https://example.com/debate',
        seriesIds: ['biden-nominee:prob'],
      },
    ],
  });
  await writeJson(path.join(dir, 'analogs.json'), {
    'fed-cut-sep': [
      { marketId: 'jobs-analog', pattern: 'Late macro swing' },
      { marketId: 'cpi-analog', pattern: 'Event-led reversal' },
    ],
    'biden-nominee': [
      { marketId: 'jobs-analog', pattern: 'Politics-to-labor comparison' },
      { marketId: 'cpi-analog', pattern: 'Rates comparison' },
    ],
  });
  return dir;
}

async function writeJson(filePath, value) {
  await writeFile(filePath, `${JSON.stringify(value, null, 2)}\n`);
}
