# Trace summary, request_id 9c3f21ab

Synthetic APM export for one failing request. This is the level of detail a triage
agent needs: which span raised, with what arguments, and what the caller sent.

```
GET /anomalies                                     28.4 ms   ERROR
├─ fastapi.request                                 28.1 ms   ERROR  http.status_code=500
│  ├─ sensor_analytics.loading.read_readings        18.6 ms   OK     rows=576
│  ├─ sensor_analytics.loading.device_series         2.2 ms   OK     rows=288 device_id=dev-001
│  └─ sensor_analytics.analysis.find_anomalies       4.9 ms   ERROR  window=1
│     └─ sensor_analytics.analysis.rolling_baseline  0.3 ms   ERROR  ValueError: window must be at least 2
```

Span tags on the error span:

| Tag | Value |
|---|---|
| `error.type` | `ValueError` |
| `error.message` | `window must be at least 2` |
| `error.handled` | `false` |
| `http.route` | `/anomalies` |
| `http.query.window` | `1` |
| `http.query.device_id` | `dev-001` |
| `caller.service` | `fleet-dashboard` |
| `caller.version` | `2.14.0` |
| `deploy.version` | `0.1.0+build.418` |

Error rate by `window` value over the incident window:

| `window` | Requests | 5xx | Notes |
|---|---|---|---|
| 12 | 1,204 | 0 | Default, unaffected |
| 24 | 96 | 0 | Unaffected |
| 1 | 431 | 431 | Every request fails |
| 0 | 58 | 0 | Succeeds, but the response reports `window: 12` |
