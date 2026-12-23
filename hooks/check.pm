package Genesis::Hook::Check::Scheduler v2.0.0;

use v5.20;
use warnings; # Genesis min perl version is 5.20

# Only needed for development
BEGIN {push @INC, $ENV{GENESIS_LIB} ? $ENV{GENESIS_LIB} : $ENV{HOME}.'/.genesis/lib'}

# Parent class inheritance
use parent qw(Genesis::Hook::Check);

# Import required functions
use Genesis qw/bail info/;

sub init {
  my ($class, %ops) = @_;
  my $obj = $class->SUPER::init(%ops);
  $obj->{ok} = 1; # Start assuming all checks will pass
  $obj->check_minimum_genesis_version('3.1.0');
  return $obj;
}

sub perform {
  my ($self) = @_;
  my $env = $self->env;
	my $cf_deployment_env = $self->env->name;
	my $cf_deployment_type = "cf";

  # Check if CF integration is configured properly when using cf-route-registrar
  if ($env->has_feature('cf-route-registrar')) {
    # Check for CF exodus data
		if (! $env->has_feature('ocfp')) {
			$cf_deployment_env = $env->lookup('params.cf_deployment_env', $cf_deployment_env);
			$cf_deployment_type = $env->lookup('params.cf_deployment_type', $cf_deployment_type);
		}

    if (!$cf_deployment_env) {
      $env->notify(
        error => "cf-route-registrar feature requires params.cf_deployment_env to be set [#R{FAILED}]"
      );
      $self->{ok} = 0;
    } else {
      my $exodus_path = $env->exodus_mount()."$cf_deployment_env/$cf_deployment_type";
      if (!$env->vault->has($exodus_path)) {
        $env->notify(
          error => "CF exodus data not found at $exodus_path (Is CF deployed?) [#R{FAILED}]"
        );
        $self->{ok} = 0;
      } else {
        $env->notify(success => "CF integration configured correctly [#G{OK}]");
      }
    }
  }

  # The feature encrypts the scheduler route, with a certificate from the CF
  if ($env->has_feature('route-tls')
      && !$env->has_feature('cf-route-registrar') && !$env->has_feature('ocfp')) {
    $env->notify(
      error => "route-tls feature requires the cf-route-registrar or ocfp feature, because it encrypts the scheduler route [#R{FAILED}]"
    );
    $self->{ok} = 0;
  } elsif ($env->has_feature('route-tls')) {
    # The manifest reads the exodus data named by these params with ocfp too
    my $cf = $env->lookup('params.cf_deployment_env', $env->name)."/".$env->lookup('params.cf_deployment_type', 'cf');
    if (!$env->exodus_lookup('app_scheduler_tls_cert', undef, $cf)) {
      $env->notify(
        error => "route-tls feature needs a certificate for the scheduler, which the exodus data of $cf does not have. Deploy the CF with a kit version that exports it, and with its app-scheduler-integration or ocfp feature [#R{FAILED}]"
      );
      $self->{ok} = 0;
    }
  }

  # The broker URL is the scheduler route, so the feature needs the route
  if ($env->has_feature('service-broker')
      && !$env->has_feature('cf-route-registrar') && !$env->has_feature('ocfp')) {
    $env->notify(
      error => "service-broker feature requires the cf-route-registrar or ocfp feature, because Cloud Controller reaches the broker through the scheduler route [#R{FAILED}]"
    );
    $self->{ok} = 0;
  }

  # Check for external postgres configuration
  if ($env->has_feature('external-postgres') && ! $env->has_feature('external-postgres-vault')) {
    my $postgres_host = $env->lookup('params.db.hostname', undef);
    if (!$postgres_host) {
      $env->notify(
        error => "External postgres feature requires params.external_db.host to be set [#R{FAILED}]"
      );
      $self->{ok} = 0;
    } else {
      $env->notify(success => "External postgres configuration found [#G{OK}]");
    }
  }

  # Return the final result
  if ($self->{ok}) {
    $env->notify(success => "environment checks [#G{OK}]");
  } else {
    $env->notify(error => "environment checks [#R{FAILED}]");
  }

  return $self->done($self->{ok});
}

1;
# vim: set ts=2 sw=2 sts=2 noet fdm=marker foldlevel=1:
