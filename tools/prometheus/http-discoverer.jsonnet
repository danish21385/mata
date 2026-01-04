/**
 * Transform the guest list into configuration of mata-http-discoverer which will provide 
 * prometheus HTTP_SD functionality.
 */

local HTTPSD_PORT = 9200;
local NODE_EXPORTER_PORT = 9100;
local CADVISOR_PORT = 9199;
local PROMETHEUS_PORT = 9090;
local GRAFANA_PORT = 3000;
local LOKI_PORT = 3100;
local PYROSCOPE_PORT = 4040;
local TEMPO_PORT = 3200;

local UNKNOWN = 'unknown';

local guestlist = import 'guestlist.libsonnet';
local hostname = std.extVar('HOSTNAME');
local profiles = std.split(std.extVar('PROFILES'),',');

// Labels for a host specified in the guest list
local labels(host) = {
  geovs_host: std.get(host, 'hostname', UNKNOWN),
  geovs_hub_role: std.get(host, 'role', UNKNOWN),
  geovs_hub_id: std.get(host, 'hub-id', UNKNOWN),
  geovs_environment: std.get(
    host, 'environment', std.get(
      guestlist.defaults, 'environment', UNKNOWN
    )
  ),
  geovs_site: std.get(
    host, 'site', std.get(
      guestlist.defaults, 'site', UNKNOWN
    )
  ),
  geovs_pool: std.get(
    host, 'pool', std.get(
      guestlist.defaults, 'pool', UNKNOWN
    )
  ),
};

// Labels for the local instance
local mataLabels = {
  geovs_host: hostname,
  geovs_hub_role: 'MATA',
  geovs_environment: 'Universal',
  geovs_pool: guestlist.defaults.pool,
  geovs_site: guestlist.defaults.site,
};

{
  // local mata targets
  targets: [
    // Node Exporter
    {
      targets: [hostname + ':' + NODE_EXPORTER_PORT],
      labels: mataLabels {
        job: 'node-exporter',
      },
    },
    // CAdvisor
    {
      targets: [hostname + ':' + CADVISOR_PORT],
      labels: mataLabels {
        job: 'cadvisor',
        __meta_discovery_interval: '2m',
      },
    },
    {
      targets: [hostname + ':' + PROMETHEUS_PORT],
      labels: mataLabels {
        job: 'prometheus',
      },
    },
    {
      targets: [hostname + ':' + GRAFANA_PORT],
      labels: mataLabels {
        job: 'grafana',
      },
    },
    {
      targets: [hostname + ':' + LOKI_PORT],
      labels: mataLabels {
        job: 'loki',
      },
    },    
  ] + (if std.member(profiles, 'TRACE') then [    
    {
      targets: [hostname + ':' + TEMPO_PORT],
      labels: mataLabels {
        job: 'tempo',
      },
    },
    {
      targets: [hostname + ':' + PYROSCOPE_PORT],
      labels: mataLabels {
        job: 'pyroscope',
      },
    }
  ] else []),
  children: [
    {
      endpoint: 'http://' + host.hostname + ':' + HTTPSD_PORT,
      labels: labels(host),
    }
    for host in std.objectValues(guestlist.guestlist)
    if host.hostname != hostname // Prevent stack overflow by referencing self
    if host.role != 'JENKINS' // Prevent Jenkins from being referenced in http-sd config
  ],
}
