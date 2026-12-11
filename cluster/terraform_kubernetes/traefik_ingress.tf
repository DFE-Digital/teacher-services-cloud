locals {
  xrealip_plugin_dir = "${path.module}/config/traefik/plugins/xrealip"

  # Files of github.com/jeppestaerk/traefik-xff-to-xrealip v0.1.3, loaded by the chart into a ConfigMap
  xrealip_plugin_source = { for f in [".traefik.yml", "go.mod", "main.go", "LICENSE"] : f => file("${local.xrealip_plugin_dir}/${f}") }

  xrealip_local_plugin_values = yamlencode({
    deployment = {
      # Traefik reads the plugin at start. The chart does not restart the pods when the ConfigMap changes, so this checksum does.
      podAnnotations = {
        "checksum/xrealip-plugin" = sha256(jsonencode(local.xrealip_plugin_source))
      }
    }
    experimental = {
      localPlugins = {
        xrealip = {
          type       = "inlinePlugin"
          moduleName = "github.com/jeppestaerk/traefik-xff-to-xrealip"
          mountPath  = "/plugins-local/src/github.com/jeppestaerk/traefik-xff-to-xrealip"
          source     = local.xrealip_plugin_source
        }
      }
    }
  })

  denyip_plugin_dir = "${path.module}/config/traefik/plugins/denyip"

  # Files of github.com/kvncrw/denyip v1.3.0, loaded by the chart into a ConfigMap.
  # LICENSE stays in the directory but is not loaded: its first line is indented, which breaks the chart's YAML block scalar.
  denyip_plugin_source = { for f in [".traefik.yml", "go.mod", "denyip.go"] : f => file("${local.denyip_plugin_dir}/${f}") }

  denyip_local_plugin_values = yamlencode({
    deployment = {
      # Traefik reads the plugin at start. The chart does not restart the pods when the ConfigMap changes, so this checksum does.
      podAnnotations = {
        "checksum/denyip-plugin" = sha256(jsonencode(local.denyip_plugin_source))
      }
    }
    experimental = {
      localPlugins = {
        denyip = {
          type       = "inlinePlugin"
          moduleName = "github.com/kvncrw/denyip"
          mountPath  = "/plugins-local/src/github.com/kvncrw/denyip"
          source     = local.denyip_plugin_source
        }
      }
    }
  })
}

resource "helm_release" "traefik-ingress" {
  count = var.enable_traefik ? 1 : 0

  name       = "traefik"
  repository = "https://traefik.github.io/charts"
  chart      = "traefik"
  version    = var.traefik_ingress_version
  namespace  = kubernetes_namespace.default_list["traefik"].metadata[0].name
  # The xrealip local plugin is only used in development and platform-test for now. The other environments still use experimental.plugins.
  values = concat(
    [file("${path.module}/config/traefik/${var.config}.values.yaml")],
    contains(["development", "platform-test"], var.config) ? [local.xrealip_local_plugin_values] : [],
    [local.denyip_local_plugin_values]
  )

  # set {
  #   name  = "service.spec.externalTrafficPolicy"
  #   value = "Local"
  # }
  set {
    name  = "service.annotations.service\\.beta\\.kubernetes\\.io/azure-pip-name"
    value = azurerm_public_ip.ingress-public-ip-traefik[0].name
    type  = "string"
  }
  # Resource group of the ingress public IP
  # The cluster managed identity must have Network Contributor role on the resource group
  set {
    name  = "service.annotations.service\\.beta\\.kubernetes\\.io/azure-load-balancer-resource-group"
    value = data.azurerm_resource_group.resource_group.name
    type  = "string"
  }
  set {
    name  = "service.annotations.service\\.beta\\.kubernetes\\.io/azure-load-balancer-health-probe-request-path"
    value = "/healthz"
    type  = "string"
  }

  # The pods mount this secret, and the chart uses it as the default TLS certificate
  depends_on = [kubernetes_secret_v1.kube_cert_secret_traefik]
}

resource "azurerm_public_ip" "ingress-public-ip-traefik" {
  count = var.add_traefik_ingress_ip ? 1 : 0

  name                = "${var.resource_prefix}-tsc-aks-nodes-${var.environment}-traefik-ingress-pip"
  location            = data.azurerm_resource_group.resource_group.location
  resource_group_name = data.azurerm_resource_group.resource_group.name
  allocation_method   = "Static"
  sku                 = "Standard"

  timeouts {}

  lifecycle { ignore_changes = [tags] }
}

resource "kubernetes_ingress_class" "nginx" {
  count = var.create_nginx_ingressclass ? 1 : 0

  metadata {
    name = "nginx"
    labels = {
      "app.kubernetes.io/name" = "ingress-nginx"
    }
  }

  spec {
    controller = "k8s.io/ingress-nginx"
  }

}
