# Allow IP addresses

These Bash scripts add missing IP addresses or CIDR blocks to Azure firewall
allow-lists. Existing rules are preserved and other settings are left unchanged,
including whether public network access is enabled.

## Scripts

| Script | Description |
| --- | --- |
| [allow-vault-ips.sh](./allow-vault-ips.sh) | Adds missing IP rules to Key Vaults. |
| [allow-storage-ips.sh](./allow-storage-ips.sh) | Adds missing IP rules to storage accounts. |
| [allow-cosmos-ips.sh](./allow-cosmos-ips.sh) | Merges missing IP rules into Cosmos DB accounts' existing allow-lists, updating once per account. |

## Requirements

- Bash 4 or later and Azure CLI (`az`).
- Sign in with `az login` using an identity with permission to read and update
  the target resources' firewall rules.

## Input files

Each script takes two single-column CSV files, **without headers or quotes**:

1. Resource IDs: one full Azure resource ID per line, for the matching resource type.
2. IP addresses: one public IPv4 address or CIDR block per line, such as:

   ```text
   203.0.113.10
   198.51.100.0/24
   ```

Blank lines are ignored. An empty IP file makes no changes. Subscriptions are
selected from the resource IDs.

## Usage

Run from this directory:

```bash
bash allow-vault-ips.sh kv-test.csv allowed-ip.csv
bash allow-vault-ips.sh kv-prod.csv allowed-ip.csv
bash allow-storage-ips.sh storage-accounts.csv allowed-ip.csv
bash allow-cosmos-ips.sh cosmos.csv allowed-ip.csv
```

These commands make live changes; there is no dry-run mode. Scripts stop on the
first error, but any earlier successful changes remain applied.
