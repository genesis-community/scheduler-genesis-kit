<!--- Release Notes for v2.1.0 -- Do not move --->
## Scheduler kit 2.1.0

This release moves the default ocf-scheduler release from 2.1.1 to 2.4.0, which verifies certificates and fixes when some schedules run. It also adds the opt-in `route-tls` feature, which encrypts the connection from the Cloud Foundry router to the scheduler.

### Upgrading

Read these before you deploy.

- **If a private CA signed your Cloud Foundry's certificates, set `params.ca_certs` first.** The scheduler and the smoke tests now verify the certificates of the CF API and UAA. Without the CA, the scheduler stops at startup and the deploy fails. If only UAA's certificate cannot be verified, the scheduler starts but answers every request with 401. You don't need the parameter when the scheduler's VM already trusts the CA.

  ```yaml
  params:
    ca_certs: |
      -----BEGIN CERTIFICATE-----
      ...
      -----END CERTIFICATE-----
  ```

- **Scheduled HTTP calls are verified too.** A call to a server with a private, expired, or wrong-name certificate used to work and now fails. `ca_certs` helps with a private CA. An expired or wrong-name certificate has to be replaced.
- **The password of the internal PostgreSQL changes.** It was a fixed one. The next deploy sets the password that the kit generated in Vault, at `role:password` under the environment's path, and gives it to the scheduler. Give it to anything else that connects to that database, such as a backup job.
- **An `@` in the password of an external database has to be written as `%40`,** in Vault or in `params.pg_password`. The scheduler refuses to start otherwise.
- **The machine that runs the `bind-scheduler` addon has to trust the CF API's certificate.** `params.ca_certs` reaches only the deployed VMs.
- **Some schedules run at other times.** For example, `H/1 * * * *` now runs every minute, where it wrongly ran once an hour. Read the [ocf-scheduler 2.4.0 notes](https://github.com/cloudfoundry-community/ocf-scheduler/releases/tag/v-2.4.0) for the full list.

### Rolling back

The first start of 2.4.0 adds three database migrations, unless the environment already ran ocf-scheduler 2.2.0 or later, as it did with the `service-broker` or `resolute` feature. ocf-scheduler 2.1.1 does not start against a database that has them. To go back to kit 2.0.0 without those features, stop the scheduler and [revert the migrations](https://github.com/cloudfoundry-community/ocf-scheduler/blob/v-2.4.0/README.md#rolling-back) first.

### New

- **The `route-tls` feature** encrypts the connection from the router to the scheduler. Without it, that connection is plain HTTP, and users' tokens and the broker password cross the network unencrypted. It is off by default, and needs `cf-route-registrar` or `ocfp`. It also needs a certificate from the Cloud Foundry kit, which arrives with genesis-community/cf-genesis-kit#240. Cloud Foundry kit 4.0.0 does not have it yet. Deploy the CF with a kit that does, then turn the feature on. The check fails with a message when the certificate is missing.
- **`params.ca_certs`** adds CAs that the scheduler and the smoke tests trust. It takes one text or a list, and can be read from Vault.
- **`params.skip_ssl_validation`** turns verification off for the CF API and UAA. Use it for testing only, because it exposes users' tokens and the CF admin password. Scheduled HTTP calls are still verified.

### Fixes

- The internal PostgreSQL uses its generated password instead of a fixed one.
- The `bind-scheduler` addon verifies the CF API's certificate before it logs in as the CF admin.
- The prompt for an external database's SSL mode offered `enable`, which the scheduler refuses. It now lists the modes that exist, and `verify-full` is the default for a new environment. An existing environment keeps the mode it has.
- The instructions for an external database named the wrong Vault path. The kit reads the settings from `db/scheduler` under the environment's path.
- The documented commands verify certificates and keep passwords and tokens off the command line.

### BOSH releases the kit pins

| Release | Version | Used |
| ------- | ------- | ---- |
| ocf-scheduler | [2.4.0](https://github.com/cloudfoundry-community/ocf-scheduler-boshrelease/releases/tag/v2.4.0), was 2.1.1 | always |
| postgres | 51 | with the internal database |
| routing | 0.343.0 | with `cf-route-registrar` or `ocfp` |
| bpm | 1.4.26 | with `cf-route-registrar` or `ocfp` |
| bosh-dns-aliases | 0.0.4 | with `cf-route-registrar` or `ocfp` |

The `service-broker` and `resolute` features no longer pin an ocf-scheduler release of their own. They used 2.3.2. The `resolute` feature still pins bpm 1.4.41, and postgres 57.0.0 with the internal database.

### Genesis minimum

This kit needs Genesis 3.1.0 or later, the same as 2.0.0.
