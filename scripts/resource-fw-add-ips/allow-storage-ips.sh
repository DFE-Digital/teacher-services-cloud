#!/usr/bin/env bash

set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "Usage: $0 <storage-accounts.csv> <allowed-ip.csv>" >&2
  exit 1
fi

storage_accounts_file=$1
allowed_ips_file=$2

if [[ ! -f $storage_accounts_file || ! -f $allowed_ips_file ]]; then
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

mapfile -t storage_account_ids < <(read_csv "$storage_accounts_file")
mapfile -t allowed_ips < <(read_csv "$allowed_ips_file")

if ((${#storage_account_ids[@]} == 0)); then
  echo "No storage account IDs found in $storage_accounts_file." >&2
  exit 1
fi

if ((${#allowed_ips[@]} == 0)); then
  echo "No IP addresses found in $allowed_ips_file; nothing to do."
  exit 0
fi

for storage_account_id in "${storage_account_ids[@]}"; do
  if [[ ! $storage_account_id =~ ^/subscriptions/([^/]+)/resourceGroups/([^/]+)/providers/Microsoft\.Storage/storageAccounts/([^/]+)$ ]]; then
    echo "Invalid storage account resource ID: $storage_account_id" >&2
    exit 1
  fi

  subscription=${BASH_REMATCH[1]}
  resource_group=${BASH_REMATCH[2]}
  account_name=${BASH_REMATCH[3]}

  existing_ips=$(az storage account show \
    --name "$account_name" \
    --resource-group "$resource_group" \
    --subscription "$subscription" \
    --query 'networkRuleSet.ipRules[].ipAddressOrRange' \
    --output tsv)

  for ip in "${allowed_ips[@]}"; do
    ip=${ip%/32}
    if grep -Fqx -- "$ip" <<< "$existing_ips"; then
      echo "$account_name already allows $ip"
    else
      echo "Adding $ip to $account_name"
      az storage account network-rule add \
        --account-name "$account_name" \
        --resource-group "$resource_group" \
        --subscription "$subscription" \
        --ip-address "$ip" \
        --output none
      existing_ips+="${existing_ips:+$'\n'}$ip"
    fi
  done
done
