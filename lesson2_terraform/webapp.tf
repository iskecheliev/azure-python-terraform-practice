# A tiny web app, only for practicing the traffic split
resource "azurerm_container_app" "web" {
  name                         = "ca-web"
  container_app_environment_id = azurerm_container_app_environment.env.id # blank 1: the same environment as the consumer
  resource_group_name          = azurerm_resource_group.rg.name
  revision_mode                = "Multiple"    # blank 2: old and new must run together
  workload_profile_name        = "Consumption" # blank 3: the default that caused the drift

  # Ingress = the app gets a public HTTPS address
  ingress {
    external_enabled = true
    target_port      = 8080 # the port the program in the container listens on

    traffic_weight {
      revision_suffix = "v1" # the old revision, by name
      percentage      = 80
    }

    traffic_weight {
      latest_revision = true # the newest revision, which will be v2
      percentage      = 20
    }
  }

  template {
    revision_suffix = "v2"
    min_replicas    = 1
    max_replicas    = 1

    container {
      name   = "web"
      image  = "mcr.microsoft.com/azurelinux/base/python:3.12" # public image, so no identity needed
      cpu    = 0.25
      memory = "0.5Gi"

      env {
        name  = "APP_VERSION"
        value = "v2"
      }

      # Replaces the image's own start command: a web server that answers with APP_VERSION
      command = ["python3", "-c", <<-EOT
        import os
        from http.server import BaseHTTPRequestHandler, HTTPServer

        class Handler(BaseHTTPRequestHandler):
            def do_GET(self):
                self.send_response(200)
                self.end_headers()
                self.wfile.write(f"Hello from {os.environ['APP_VERSION']}\n".encode())

        HTTPServer(("", 8080), Handler).serve_forever()
      EOT
      ]
    }
  }
}
