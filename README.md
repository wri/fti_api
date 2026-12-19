# OPEN TIMBER PORTAL API #

Ruby on Rails backend for the [Open Timber Portal](https://opentimberportal.org),
serving the public portal and the observations tool. It exposes a JSON API, an
admin interface, and background processing (Sidekiq) for imports, notifications,
and scheduled jobs.

- **Local development:** [Docker](#using-docker) or [natively](#natively)
- **Deployment & hosting:** [Deployment](#deployment) · [infrastructure/](infrastructure/README.md)

## DOCUMENTATION ##

[API Documentation](https://fti-api-documentation.herokuapp.com)

## USAGE ##

  Start by checking out the project from github

```
git clone https://github.com/wri/fti_api.git
cd fti_api
```

  You can either run the application natively, or inside a docker container.

## USING DOCKER ##

### REQUIREMENTS FOR DOCKER ###

  If You are going to use containers, You will need:

- [Docker](https://www.docker.com/)
- [docker-compose](https://docs.docker.com/compose/)

### RUNNING SERVICES IN DOCKER ###

#### POSTGRES

PostgreSQL database with PostGIS will run by default on standard 5432 port. You can change it with `POSTGRES_PORT` env variable.

Here are example settings for `.env` file:

```
POSTGRES_HOST=localhost
POSTGRES_PORT=5432
POSTGRES_USER=postgres

# optional
POSTGRES_PASSWORD=postgres
POSTGRES_DATABASE=otp_database
```

And run container

```
docker-compose up -d db
```

#### REDIS

Redis will run by default on standard 6379 port. You can change it with `REDIS_PORT` env variable. You can also change the URL with `REDIS_URL` env variable.

Here are example settings for `.env` file:

```
REDIS_PORT=6380
REDIS_URL="redis://localhost:${REDIS_PORT}/0"
```

And run container

```
docker-compose up -d redis
```

We are using sidekiq for background jobs. You can run it with:

```
bundle exec sidekiq
```

Or better to run all mentioned services along with application with simply

```
bin/dev
```

## NATIVELY ##

### REQUIREMENTS ###

  - **Ruby version:** 4.0.10
  - **PostgreSQL 18** with **PostGIS 3.6**

**Just execute the script file in `bin/setup`**

  Depends on OPEN TIMBER PORTAL [repository](https://github.com/wri/fti_api)

**or install the dependencies manually:**

### Install global dependencies: ###

    gem install bundler

### Install gems: ###

    bundle install

### Set up the database ###

    cp env.sample .env

    bundle exec rake db:create
    bundle exec rake db:schema:load

### Load sample data: ###

    bundle exec rake db:seed

### Run all development services: ###

    bin/dev

`bin/dev` starts the processes from `Procfile.dev` (Rails, the Postgres and Redis containers, Sidekiq).
If [tmux](https://github.com/tmux/tmux) is installed it uses [Overmind](https://github.com/DarthSim/overmind)
(the `overmind` gem is installed on first run), otherwise foreman. Overmind runs every process in its own
tmux window, so a single process can be restarted or debugged while the others keep running.

### Run only selected services: ###

    bin/dev -l db,redis,sidekiq   # only these processes
    bin/dev -x web                # all processes except web

Without tmux (foreman) use `bin/dev -m "redis=1,db=1,sidekiq=1"` instead.

### Restart or debug a single process: ###

Run these in another terminal while `bin/dev` is running:

    overmind restart web      # restart Rails only, e.g. after changing an initializer
    overmind stop sidekiq     # stop one process; `overmind restart sidekiq` starts it again
    overmind status           # list processes and whether they are running
    overmind connect web      # attach to the Rails window

`overmind connect web` gives you the interactive prompt when Rails stops at a `debugger` / `binding.irb` call.
Detach with `Ctrl-b d`. `Ctrl-c` would kill the process, and when one process dies Overmind stops all the others.

### Load remote database locally

Project is using [capistrano-db-tasks](https://github.com/sgruhier/capistrano-db-tasks) gem to load remote database locally.

There are also couple rake tasks to help with that:

To download compressed remote database dump to local machine and keep it in `db/dumps` directory:

```
bin/rails db:download [SERVER=production(default)|staging] [SMALL=1]
```

To restore local database from the dump file:

```
bin/rails db:restore_from_file [FILE=db/dumps/example.sql[.gz]]
```
FILE is optional, by default it loads latest dump file by modification time.

To restore DB from the server without keeping the downloaded dump file:

```
bin/rails db:restore_from_server [SERVER=production(default)|staging] [SMALL=1]
```

## TEST ##

Run rspec:

```ruby
bundle exec rspec
```

You can also run tests in parallel. To do that you need to create a test database for each parallel process:

```ruby
bundle exec rake parallel:create
bundle exec rake parallel:prepare
```

And then run the tests:

```ruby
bundle exec parallel:spec
```

To drop all test databases:

```ruby
bundle exec rake parallel:drop
```

For more information about parallel tests check [parallel_tests gem.](https://github.com/grosser/parallel_tests)

### Running single test faster with spring ###

You can use spring to run single tests faster. There is bin/rspec stub that will run the tests with spring. You can use it like this:

```ruby
bin/rspec spec/models/user_spec.rb
```

or just prepend spring to the command:

```ruby
bundle exec spring rspec spec/models/user_spec.rb
```

## DOCUMENTATION ##

### API ###

The API is documented used swagger and can be found in `/docs`.

To regenerate the api documentation run:

```ruby
bin/rails docs:generate
```

## DEPLOYMENT ##

Each environment (staging, production) is a single self-contained EC2 host running
the whole stack — nginx, puma, Sidekiq, and self-hosted PostgreSQL+PostGIS and
Redis. The provisioning is split across three layers:

- **Terraform** owns the AWS resources (VPC, EC2, Elastic IP, S3, snapshots).
- **`bin/provision`** configures the host OS and software (nginx, certbot, DB,
  Redis, Ruby, systemd units).
- **Capistrano** deploys the application.

See [infrastructure/README.md](infrastructure/README.md) for the full architecture
overview and Terraform usage, and the
[server migration runbook](infrastructure/SERVER_MIGRATION.md) for moving an
environment to a new host with minimal downtime.

Deploy to production with `cap production deploy` — it will deploy the `master` branch.

To deploy the API to staging environment use `cap staging deploy`, by default that will deploy `staging` branch, but you can change it with `BRANCH` env variable (ex. `cap staging deploy BRANCH=develop`)

After deployment crontab will be automatically updated with the new cron jobs. (check config/schedule.rb for more details)

## CONTRIBUTING ##

### BEFORE CREATING A PULL REQUEST ###

Please check all of [these points](https://github.com/wri/fti_api/blob/master/CONTRIBUTING.md).

1. Fork it!
2. Create your feature branch: `git checkout -b feature/my-new-feature`
3. Commit your changes: `git commit -am 'Add some feature'`
4. Push to the branch: `git push origin feature/my-new-feature`
5. Submit a pull request :D
