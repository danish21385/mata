local guestlist = import "guestlist.libsonnet";
local CADVISOR_PORT = 9199;
local PROMETHEUS_PORT = 9090;
local GRAFANA_PORT = 3000;
local NODE_EXPORTER_PORT = 9100;
local MYSQLD_EXPORTER_PORT = 9104;
local PROMTAIL_PORT = 9080;
local DOCKER_PORT = 9323;

local UNKNOWN = "unknown";

{
  [box + ".json"]:
    local guest = guestlist.guestlist[box];

    // Mixin encompassing common labels
    local commonLabels = {
      "geovs_host": guest.hostname,
      "geovs_hub_role": guest.role,
      "geovs_environment": std.get(
        guest, "environment", std.get(
          guestlist.defaults, "environment", UNKNOWN
        )
      ),
      "geovs_site": std.get(
        guest, "site", std.get(
          guestlist.defaults, "site", UNKNOWN
        )
      ),
      "geovs_pool": std.get(
        guest, "pool", std.get(
          guestlist.defaults, "pool", UNKNOWN
        )
      )
    }
    + (if std.member(['RCC', 'NCC', 'NDC', 'MARIADB'], guest.role) then {
      "geovs_hub_id": std.get(guest, "hub-id", UNKNOWN)
    } else {});
  
    local defaultTargets = [
      // Node Exporter
      {
        "targets": [ guest.hostname + ":" + NODE_EXPORTER_PORT ],
        "labels": commonLabels {
          "job": "node_exporter"
        }
      },
      // CAdvisor
      {
        "targets": [ guest.hostname + ":" + CADVISOR_PORT ],
        "labels": commonLabels {
          "job": "cadvisor",
          "__meta_discovery_interval": "2m"
        }
      },
      // Mysqld Exporter
      {
        "targets": [ guest.hostname + ":" + MYSQLD_EXPORTER_PORT ],
        "labels": commonLabels {
          "__meta_discovery_path": "/metrics",
          "job": "mysqld_exporter"
        }
      },
      // Promtail
      {
        "targets": [ guest.hostname + ":" + PROMTAIL_PORT ],
        "labels": commonLabels {
          "__meta_discovery_path": "/metrics",
          "job": "promtail"
        }
      },
      // Docker
      {
        "targets": [ guest.hostname + ":" + DOCKER_PORT ],
        "labels": commonLabels {
          "__meta_discovery_path": "/metrics",
          "job": "docker"
        }
      },
    ];

    // Expose promethreus metrics for the Jenkins host:
    local jenkinsTargets = [
      {
        "targets": [ guest.hostname ],
        "labels": commonLabels {
          "__meta_discovery_path": "/prometheus",
          "job": "jenkins"
        }
      }
    ];

    // Select targets based on role
    local  targets = {
      'JENKINS': jenkinsTargets,
      // Do not include default targets if guest is geovs hub or MATA box
      // these guests will now be covered by HTTP-SD
      'RCC': [],
      'NDC': [],
      'NCC': [],
      'MATA': [],
      'NODE_RED': [],
      'JENKINS_AGENT' : []
    };
    
    (std.get(targets, guest.role, defaultTargets))
    
  for box in std.objectFields(guestlist.guestlist)
}
