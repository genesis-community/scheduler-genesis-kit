<!--- Release Notes for v2.0.0 -- Do not move --->
## Scheduler kit 2.0.0

This release adds an opt-in service broker, an opt-in resolute feature for ubuntu-resolute stemcells, and the `bind-scheduler` addon. It also moves the default ocf-scheduler release from 2.0.0 to 2.1.1.

### Breaking changes

No parameter or feature is removed, so you don't have to edit an environment file to take this release. One change in behavior needs your attention, because the default ocf-scheduler release moves from 2.0.0 to 2.1.1. Release 2.1.1 limits each caller to their own spaces. A caller without `cloud_controller.admin` now needs the space developer role in the space of the app, job, or call they name. The scheduler answers 403 when someone lists or creates in another space, and 404 when they name another tenant's job, call, or schedule. Before you redeploy, check that anything calling the scheduler API, such as automation or a pipeline, uses an account that holds that role in the right spaces. The scheduler stores a call's `auth_header` and sends it when the call runs, but no response returns it any more.

Two features need extra care when you turn them on. The `service-broker` feature refuses to deploy without either `cf-route-registrar` or `ocfp`, because Cloud Controller reaches the broker through the scheduler route. The `resolute` feature sets the stemcell OS to ubuntu-resolute and refuses a `params.stemcell_os` set to anything else, and the kit also refuses ubuntu-resolute without the feature. Moving an existing deployment from noble to resolute with its data kept leaves the postgres databases with a collation version mismatch, and MANUAL.md has the one-time rebuild to run afterward.

### Genesis minimum

This kit needs Genesis 3.1.0 or later, the same as 1.1.1.

### BOSH releases the kit pins

By default the kit pins these releases.

- ocf-scheduler 2.1.1
- postgres 51, only with the internal database
- routing 0.343.0, with `cf-route-registrar` or `ocfp`
- bpm 1.4.26, with `cf-route-registrar` or `ocfp`
- bosh-dns-aliases 0.0.4, with `cf-route-registrar` or `ocfp`

The `service-broker` and `resolute` features pin ocf-scheduler 2.3.2 in place of 2.1.1, because the broker properties exist from 2.2.0 on and 2.1.1 and older call `chpst`, which resolute doesn't ship. The `resolute` feature also pins bpm 1.4.41, and postgres 57.0.0 with the internal database, because older releases don't build on resolute.

### Features

The `service-broker` feature serves the Open Service Broker API from the scheduler, so Cloud Foundry can register it and developers can create and bind a scheduler service. The kit generates the broker password in Vault and publishes `broker_url`, `broker_username`, and `broker_password` in the scheduler's exodus data. The `broker_orgs` parameter lists the orgs that can see the service, and the scheduler refuses job creation for apps that have no binding.

The `bind-scheduler` addon is restored, and it enables access to the service for the orgs in `broker_orgs`.

The `resolute` feature is opt-in, and the default stemcell stays ubuntu-noble.

### Fixes

The hooks now resolve the Genesis library fallback path correctly. The old path had a stray dot and never resolved, and the search path was added too late to matter. The scheduler usage and smoke-test documentation is corrected as well.
