#!/usr/bin/env bash

set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "Usage: $0 <cosmos-accounts.csv> <allowed-ip.csv>" >&2
  exit 1
fi

cosmos_accounts_file=$1
allowed_ips_file=$2

if [[ ! -f $cosmos_accounts_file || ! -f $allowed_ips_file ]]; then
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

mapfile -t cosmos_account_ids < <(read_csv "$cosmos_accounts_file")
mapfile -t allowed_ips < <(read_csv "$allowed_ips_file")

if ((${#cosmos_account_ids[@]} == 0)); then
  echo "No Cosmos DB account IDs found in $cosmos_accounts_file." >&2
  exit 1
fi

if ((${#allowed_ips[@]} == 0)); then
  echo "No IP addresses found in $allowed_ips_file; nothing to do."
  exit 0
fi

for cosmos_account_id in "${cosmos_account_ids[@]}"; do
  if [[ ! $cosmos_account_id =~ ^/subscriptions/([^/]+)/resourceGroups/([^/]+)/providers/Microsoft\.DocumentDB/databaseAccounts/([^/]+)$ ]]; then
    echo "Invalid Cosmos DB account resource ID: $cosmos_account_id" >&2
    exit 1
  fi

  subscription=${BASH_REMATCH[1]}
  resource_group=${BASH_REMATCH[2]}
  account_name=${BASH_REMATCH[3]}

  existing_ips=$(az cosmosdb show \
    --name "$account_name" \
    --resource-group "$resource_group" \
    --subscription "$subscription" \
    --query 'ipRules[].ipAddressOrRange' \
    --output tsv)

  changed=false
  for ip in "${allowed_ips[@]}"; do
    ip=${ip%/32}
    if grep -Fqx -- "$ip" <<< "$existing_ips"; then
      echo "$account_name already allows $ip"
    else
      echo "Adding $ip to $account_name"
      existing_ips+="${existing_ips:+$'\n'}$ip"
      changed=true
    fi
  done

  if [[ $changed == true ]]; then
    # Cosmos DB replaces the IP list, so include all existing rules.
    az cosmosdb update \
      --name "$account_name" \
      --resource-group "$resource_group" \
      --subscription "$subscription" \
      --ip-range-filter "${existing_ips//$'\n'/,}" \
      --output none
  fi
done
