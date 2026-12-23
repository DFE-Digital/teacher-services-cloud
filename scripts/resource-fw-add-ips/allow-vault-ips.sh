#!/usr/bin/env bash

set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "Usage: $0 <key-vaults.csv> <allowed-ip.csv>" >&2
  exit 1
fi

key_vaults_file=$1
allowed_ips_file=$2

if [[ ! -f $key_vaults_file || ! -f $allowed_ips_file ]]; then
  echo "Both CSV files must exist." >&2
  exit 1
fi

read_csv() {
  local value
  while IFS= read -r value || [[ -n $value ]]; do
    value=${value%$'\r'}
    [[ -z $value ]] || printf '%s\n' "$value"
  done < "$1"
}

mapfile -t key_vault_ids < <(read_csv "$key_vaults_file")
mapfile -t allowed_ips < <(read_csv "$allowed_ips_file")

if ((${#key_vault_ids[@]} == 0)); then
  echo "No Key Vault IDs found in $key_vaults_file." >&2
  exit 1
fi

if ((${#allowed_ips[@]} == 0)); then
  echo "No IP addresses found in $allowed_ips_file; nothing to do."
  exit 0
fi

for key_vault_id in "${key_vault_ids[@]}"; do
  if [[ ! $key_vault_id =~ ^/subscriptions/([^/]+)/resourceGroups/([^/]+)/providers/Microsoft\.KeyVault/vaults/([^/]+)$ ]]; then
    echo "Invalid Key Vault resource ID: $key_vault_id" >&2
    exit 1
  fi

  subscription=${BASH_REMATCH[1]}
  resource_group=${BASH_REMATCH[2]}
  vault_name=${BASH_REMATCH[3]}

  existing_ips=$(az keyvault show \
    --name "$vault_name" \
    --resource-group "$resource_group" \
    --subscription "$subscription" \
    --query 'properties.networkAcls.ipRules[].value' \
    --output tsv)

  for ip in "${allowed_ips[@]}"; do
    if grep -Fqx -- "$ip" <<< "$existing_ips"; then
      echo "$vault_name already allows $ip"
    else
      echo "Adding $ip to $vault_name"
      az keyvault network-rule add \
        --name "$vault_name" \
        --resource-group "$resource_group" \
        --subscription "$subscription" \
        --ip-address "$ip" \
        --output none
      existing_ips+="${existing_ips:+$'\n'}$ip"
    fi
  done
done
