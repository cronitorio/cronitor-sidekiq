# Sidekiq Cronitor (Deprecated)

![Tests](https://github.com/cronitorio/cronitor-sidekiq/workflows/Tests/badge.svg)

> **Deprecation Notice:** `sidekiq-cronitor` is deprecated. The Sidekiq integration now lives directly in the [`cronitor`](https://github.com/cronitorio/cronitor-ruby) gem as `Cronitor::Sidekiq`, and registers its server middleware automatically when Sidekiq is loaded.
>
> `sidekiq-cronitor` 4.0 is a thin compatibility shim that forwards `Sidekiq::Cronitor` constants to `Cronitor::Sidekiq` so existing apps can upgrade smoothly.

## Migration

1. **Update your `Gemfile`:** remove `sidekiq-cronitor` and keep `cronitor` (a version that includes `Cronitor::Sidekiq`):

   ```ruby
   gem 'sidekiq'
   gem 'cronitor', '~> 6.0'
   ```

2. **Remove manual middleware registration (optional while on `sidekiq-cronitor` 4.x):**

   `cronitor` automatically registers `Cronitor::Sidekiq::ServerMiddleware` with Sidekiq. You can delete:

   ```ruby
   Sidekiq.configure_server do |config|
     config.server_middleware do |chain|
       chain.add Sidekiq::Cronitor::ServerMiddleware
     end
   end
   ```

   Leaving it in place while on `sidekiq-cronitor` 4.x is harmless: `Sidekiq::Cronitor::ServerMiddleware` is the exact same class object as `Cronitor::Sidekiq::ServerMiddleware`, so Sidekiq's middleware chain deduplicates it.

3. **Keep your existing job options and configuration:** `cronitor_key`, `cronitor_disabled`, `cronitor_enabled`, and `Cronitor.auto_discover_sidekiq` (`CRONITOR_AUTO_DISCOVER_SIDEKIQ`) are unchanged.

> **Behavior change:** with sidekiq-cronitor 3.x, jobs were monitored only after you added the middleware yourself. Now the middleware is registered automatically in every Sidekiq server process that loads `cronitor`, so apps that required the gem without registering it (for example only for schedule sync, or a conditional `chain.add`) will start pinging. Set `Cronitor::Sidekiq.auto_enable = false` (before Sidekiq starts) to keep the old opt-in behavior, or `Cronitor.auto_discover_sidekiq = false` to limit monitoring to jobs that opt in.

4. **Update periodic/scheduled job sync calls** (if you use Sidekiq Enterprise Periodic Jobs or `sidekiq-scheduler`):

   ```ruby
   # Before
   Sidekiq::Cronitor::PeriodicJobs.sync_schedule!
   Sidekiq::Cronitor::SidekiqScheduler.sync_schedule!

   # After
   Cronitor::Sidekiq::PeriodicJobs.sync_schedule!
   Cronitor::Sidekiq::SidekiqScheduler.sync_schedule!
   ```

See the [`cronitor-ruby` README](https://github.com/cronitorio/cronitor-ruby) for full Sidekiq, configuration, and error tracking documentation.

## Development

```sh
bundle install
bundle exec rake
```

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).
