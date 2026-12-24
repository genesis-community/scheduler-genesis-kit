# Addon Scripts Documentation

The OCF Scheduler Genesis Kit provides several addon scripts that automate common tasks after deployment. These scripts are executed using the `genesis do` command.

## Available Addons

### `setup-cf-plugin`

Installs the OCF Scheduler plugin for the Cloud Foundry CLI, which allows you to manage scheduled jobs directly through the CF CLI.

**Usage:**
```bash
genesis do myenv setup-cf-plugin
```

**What it does:**
1. Asks GitHub for the latest release of [ocf-scheduler-cf-plugin](https://github.com/cloudfoundry-community/ocf-scheduler-cf-plugin)
2. Downloads the file for the operating system and processor of the machine you run it on
3. Installs it into the cf CLI of the user who runs it, and replaces a plugin that is already installed
4. Displays the installed plugin information

The addon always installs the latest plugin, whichever version of the scheduler is deployed. It replaces an installed plugin with or without the `-f` option, which remains only so that older scripts keep working.

It installs the plugin only on the machine you run it on. Other people install it on their own machines, as the plugin's README describes under [How to install](https://github.com/cloudfoundry-community/ocf-scheduler-cf-plugin#how-to-install).

**Requirements:**
- Linux or macOS
- Cloud Foundry CLI, `curl` and `jq` installed on the local machine
- Internet access to `api.github.com` and `github.com`

### `bind-scheduler`

Registers the scheduler service broker with your Cloud Foundry deployment, making the scheduler service available in the marketplace for the orgs you choose.

**Usage:**
```bash
genesis do myenv bind-scheduler
```

**What it does:**
1. Logs in to Cloud Foundry using admin credentials from the CF deployment exodus data
2. Creates the service broker for the scheduler, or updates it if it already exists, with the broker URL and credentials from the scheduler's own exodus data
3. Enables the service for each org in `params.broker_orgs`, or for each org named with `-o ORG`, and never for every org at once
4. With `--prune`, disables access for any org that is no longer listed

The environment must use the `service-broker` feature.

The addon verifies the certificate of the CF API before it logs in, unless `params.skip_ssl_validation` is `true`. If a private CA signed that certificate, the machine that you run the addon on has to trust the CA: `params.ca_certs` reaches only the deployed VMs.

**Requirements:**
- Cloud Foundry CLI installed on the local machine
- Admin access to the Cloud Foundry deployment
- The scheduler deployment must be running

### `smoke-tests`

Runs smoke tests to verify that the scheduler deployment is working correctly.

**Usage:**
```bash
genesis do myenv smoke-tests
```

**What it does:**
1. Executes the smoke-tests errand in the BOSH deployment
2. Creates a service instance
3. Schedules a test job
4. Verifies the job executes correctly
5. Cleans up test resources

**Requirements:**
- The scheduler deployment must be running
- Admin access to the Cloud Foundry deployment

## Common Command Patterns

### Complete Post-Deployment Setup

After deploying the scheduler, run the following commands in sequence:

```bash
# Set up the CF CLI plugin
genesis do myenv setup-cf-plugin

# Register the service broker
genesis do myenv bind-scheduler

# Verify everything works
genesis do myenv smoke-tests
```

### Updating After Config Changes

After making configuration changes and redeploying:

```bash
# Update the service broker
genesis do myenv bind-scheduler

# Verify changes didn't break anything
genesis do myenv smoke-tests
```

## Implementation Details

The addon scripts are implemented as Perl modules located in the `hooks/` directory:

- `addon-setup-cf-plugin~sp.pm`: Implements the setup-cf-plugin addon
- `addon-bind-scheduler~bs.pm`: Implements the bind-scheduler addon
- `addon-smoke-tests~st.pm`: Implements the smoke-tests addon

These modules use the Genesis hook infrastructure to interact with the deployment and provide consistent error handling and reporting.