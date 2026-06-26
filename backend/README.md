# Vantage Agent Backend

Tiny stateless prototype backend for the P0 Flutter scaffold.

It exposes one endpoint:

```http
POST /agent
Content-Type: application/json

{
  "marketId": "fed-cut-sep",
  "intent": "explain_move",
  "question": "What happened here?",
  "activeLayers": ["fed-cut-sep:prob"],
  "context": { "window": [12, 18] }
}
```

The response is a deterministic `DashboardSpec` JSON payload compatible with the app contract:

- `explain_move` returns an `agentNarrative`.
- `overlay` returns a `normalizedOverlay` plus an `agentNarrative`.
- `analogs` returns a `similarResolved` component plus an `agentNarrative`.

No real LLM call is made in P0. The code keeps the seam behind `AgentEngine`; `DeterministicAgentEngine` is wired by default, and `ClaudeAgentEngine` is a placeholder for the post-P0 call path.

## Seed Data

By default the server reads the same bundled dataset shape from `../assets`:

```text
assets/
  markets.json
  series.json
  events.json
  analogs.json
```

Expected minimal shapes:

```json
// markets.json
{
  "markets": [
    { "id": "fed-cut-sep", "title": "Fed cut in September", "status": "resolved" }
  ]
}
```

```json
// series.json
{
  "series": [
    {
      "id": "fed-cut-sep:prob",
      "marketId": "fed-cut-sep",
      "points": [{ "ts": "2024-09-01", "probability": 42 }]
    },
    {
      "id": "wti_crude",
      "title": "WTI crude",
      "points": [{ "ts": "2024-09-01", "value": 74.2 }]
    }
  ]
}
```

```json
// events.json
{
  "events": [
    {
      "id": "jobs_report",
      "marketId": "fed-cut-sep",
      "ts": "2024-09-01",
      "label": "Jobs report",
      "description": "Curated event note",
      "sourceUrl": "https://example.com"
    }
  ]
}
```

```json
// analogs.json
{
  "fed-cut-sep": [
    { "marketId": "resolved-analog", "pattern": "Late swing around a macro event" }
  ]
}
```

Arrays or object maps are both accepted for markets, series, and events. Analogs can be a map keyed by base market id or an array of records with `{ "marketId": "...", "analogs": [...] }`.

## Validation

Before a `DashboardSpec` is returned, the backend validates:

- `baseMarketId`, component market refs, series refs, event annotations, and evidence refs exist in the seed data.
- `agentNarrative` always includes `confidence` and `caveat`.
- Evidence refs use `event:<id>`, `market:<id>`, or `series:<id>`.
- Numeric tokens in user-facing narrative text must already appear somewhere in the seed JSON. This prevents the agent path from emitting invented values.

## Run

```sh
cd backend
npm test
npm start
```

The server listens on `PORT` or `8787` by default.

To point at another seed-data directory:

```sh
VANTAGE_ASSETS_DIR=/absolute/path/to/assets npm start
```

Health check:

```sh
curl http://localhost:8787/health
```

Agent request:

```sh
curl -s http://localhost:8787/agent \
  -H 'content-type: application/json' \
  -d '{"marketId":"fed-cut-sep","intent":"overlay","question":"Overlay WTI crude"}'
```
