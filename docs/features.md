# Feature Documentation

This document details the available features of the OCF Scheduler Genesis Kit.

## Available Features

### Internal PostgreSQL (Default)

By default, the kit deploys a colocated PostgreSQL instance on the scheduler VM. This is suitable for development, testing, and small-scale production deployments. The kit generates its password in vault, and every deploy applies it.

### `external-postgres`

Configures the scheduler to use an external PostgreSQL database instead of the colocated one. Configuration is provided via params in the environment file.

**Environment configuration:**
```yaml
features:
  - external-postgres

params:
  pg_scheme:   "postgres://"
  pg_username: "scheduler"
  pg_password: "superSecretPassword"
  pg_hostname: "my-database-host.example.com"
  pg_port:     "5432"
  pg_sslmode:  "verify-full"
  pg_database: "scheduler"
```

### `external-postgres-vault`

Similar to `external-postgres`, but retrieves database connection information from Vault instead of the environment file. This is the recommended approach for production environments as it keeps credentials secure.

**Environment configuration:**
```yaml
features:
  - external-postgres-vault
```

**Vault configuration:**
```bash
# safe asks for the password
safe set secret/myenv/ocf-scheduler/db/scheduler \
  hostname="my-database-host.example.com" \
  port="5432" \
  username="scheduler" \
  scheme="postgres://" \
  sslmode="verify-full" \
  database="scheduler" \
  password
```

The following vault paths are used:
```
secret/$env/ocf-scheduler/db/scheduler:scheme
secret/$env/ocf-scheduler/db/scheduler:username
secret/$env/ocf-scheduler/db/scheduler:password
secret/$env/ocf-scheduler/db/scheduler:hostname
secret/$env/ocf-scheduler/db/scheduler:port
secret/$env/ocf-scheduler/db/scheduler:sslmode
secret/$env/ocf-scheduler/db/scheduler:database
```

### `cf-route-registrar`

Enables automatic route registration with Cloud Foundry. This creates a route for the scheduler API at `scheduler.<cf_system_domain>`.

**Environment configuration:**
```yaml
features:
  - cf-route-registrar
```

### `route-tls`

Encrypts the connection from the Cloud Foundry router to the scheduler. Without it, that connection is plain HTTP, and users' tokens and the broker password cross the network unencrypted. It needs either `cf-route-registrar` or `ocfp`.

**Release 2.3.2 and earlier cannot serve over TLS.** With one of them, the route stops working when this feature is on. Use it only with a later release.

The scheduler serves with a certificate that the Cloud Foundry kit issues, so turn it on in this order:

1. Deploy the CF with a kit version that issues the certificate, and with its `app-scheduler-integration` or `ocfp` feature.
2. Add `route-tls` to this environment and deploy it.

```yaml
features:
  - cf-route-registrar
  - route-tls
```

The router answers 526 when it doesn't trust the certificate or when the certificate has expired. The certificate is renewed with the CF's other certificates. After you renew them, deploy the CF first and then this environment, so that the scheduler gets the new one.

### `service-broker`

Serves the Open Service Broker API from the scheduler, so Cloud Foundry can register it and developers can create and bind a scheduler service. It needs ocf-scheduler 2.2.0 or later and either `cf-route-registrar` or `ocfp`.

**Parameters**:
- `broker_orgs` lists the orgs that can see the service. The `bind-scheduler` addon enables access for these orgs only.

The kit generates the broker password in vault and publishes `broker_url`, `broker_username`, and `broker_password` in the scheduler's exodus data. The scheduler refuses job creation for apps that have no binding.

## Feature Compatibility

| Feature Combination | Compatible | Notes |
|---------------------|------------|-------|
| internal-postgres (default) + cf-route-registrar | Yes | Standard deployment |
| external-postgres + cf-route-registrar | Yes | Production recommended |
| external-postgres-vault + cf-route-registrar | Yes | Most secure option |
| route-tls + cf-route-registrar or ocfp | Yes | Encrypts the route; needs a release after 2.3.2 |
| external-postgres + external-postgres-vault | No | Use one database config method |

## Feature Details

### Internal PostgreSQL

When using the internal PostgreSQL database:

- PostgreSQL is colocated on the scheduler VM
- Database credentials are generated and stored in Vault
- Database persistence depends on the VM's persistent disk
- Database is automatically configured during deployment

### External PostgreSQL Considerations

When using an external PostgreSQL database:

- The database must already exist before deployment
- The specified user must have all necessary permissions
- Connection is verified during pre-deploy hooks
- Database migrations are applied automatically
- For high availability, consider using a database service or cluster

### CF Route Registrar Details

The route registrar:

- Extracts CF deployment information from the specified CF deployment
- Registers a route in the system domain
- Updates route registration if the scheduler VM changes
- Requires the CF deployment to be accessible from the scheduler VM