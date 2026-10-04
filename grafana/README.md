# Grafana (Docker Compose)

Metrics dashboards — [Grafana Docker install](https://grafana.com/docs/grafana/latest/setup-grafana/installation/docker/) · [Docker Hub `grafana/grafana`](https://hub.docker.com/r/grafana/grafana) · [Prometheus](https://prometheus.io/docs/introduction/overview/)

Image: **`grafana/grafana`** (official; same family as `docker run … grafana/grafana`).

This folder also includes **Prometheus** and **node_exporter** so you have host CPU/RAM/disk metrics after you add the datasource — that part is a homelab bundle, not Grafana’s minimal one-container example. Runs on Pi or client servers (ARM64/AMD64).

## Setup

```bash
cd ~/docker-apps/grafana
cp env.example .env
nano .env   # set GRAFANA_ADMIN_PASSWORD
docker compose up -d
```

UI: `http://<HOST>:3030` — login from `.env` (default user name `admin`; set a strong `GRAFANA_ADMIN_PASSWORD` instead of the image default `admin/admin`).

## Add Prometheus as datasource

1. **Connections** → **Data sources** → **Add data source** → **Prometheus**
2. URL: `http://prometheus:9090` (works from inside the Grafana container on the compose network)
3. **Save & test**

Import a **Node Exporter Full** dashboard from [grafana.com/grafana/dashboards](https://grafana.com/grafana/dashboards/) (e.g. ID `1860`) with the Prometheus datasource.

## Remote hosts

This compose scrapes **this machine only**. For multiple client servers, add Prometheus `scrape_configs` targets (or run one Prometheus per site and point Grafana at each).

## Data

Named volumes `grafana_data` and `prometheus_data`. Back up or export dashboards as needed.

## Day-to-day

```bash
docker compose pull && docker compose up -d
docker compose logs -f grafana
```

After editing `prometheus/prometheus.yml`:

```bash
docker compose exec prometheus kill -HUP 1
# or: docker compose restart prometheus
```
