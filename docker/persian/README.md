# Running the Persian OpenProject on your own server

This directory starts OpenProject with everything set up for Persian: right-to-left layout, Jalali calendar, Persian
digits, a Saturday to Wednesday work week, Tehran time and rial as the currency.

You need Docker with the Compose plugin. Plan for 4 CPU cores and 4 GB of memory on the server. Building the image needs
about 8 GB.

## Install

1. Create the configuration and fill in every value.

   ```shell
   cd docker/persian
   cp .env.example .env
   ```

2. Build the image from this repository.

   ```shell
   docker compose build web
   ```

3. Start it. The first start creates the database and the demo projects, which takes about a minute.

   ```shell
   docker compose up -d
   docker compose logs -f seeder
   ```

4. Open the address from `HOST_NAME` and sign in as `admin` with the password from `ADMIN_PASSWORD`. You are asked to
   change it.

### If the server cannot reach Docker Hub

Build the image on a machine that can and copy it over, together with this directory.

```shell
docker compose build web
docker pull postgres:17 && docker pull memcached:1.6
docker save openproject-persian:latest postgres:17 memcached:1.6 | gzip > openproject-persian.tar.gz

# on the server
gunzip -c openproject-persian.tar.gz | docker load
docker compose up -d --no-build
```

## HTTPS

The web server only listens on `127.0.0.1:8080`. Put a reverse proxy such as nginx in front of it that terminates TLS and
forwards the `Host` and `X-Forwarded-Proto` headers. For a trial without a proxy, set `HTTPS=false`,
`LISTEN=0.0.0.0:8080` and add the port to `HOST_NAME`.

## Email and other settings

Every setting can be given as an environment variable in `extra.env` next to the compose file, for example:

```shell
OPENPROJECT_EMAIL__DELIVERY__METHOD=smtp
OPENPROJECT_SMTP__ADDRESS=mail.example.ir
OPENPROJECT_SMTP__PORT=587
OPENPROJECT_SMTP__USER__NAME=openproject@example.ir
OPENPROJECT_SMTP__PASSWORD=secret
OPENPROJECT_MAIL__FROM=openproject@example.ir
```

See the [list of all variables](../../docs/installation-and-operations/configuration/environment/README.md).
Do not set `OPENPROJECT_AVAILABLE__LANGUAGES` there before the first start, as creating the database fails with it.

## After the installation

- Lunar holidays, such as Ashura or Eid al-Fitr, move every year. Add them under *Administration → Calendars and dates*.
  The holidays with a fixed date are there for the next years already.
- Visitors who are not signed in see the language of their browser. To always show Persian, make it the only available
  language under *Administration → System settings → Languages*.
- To show Gregorian dates in Persian, set `OPENPROJECT_JALALI__CALENDAR=false`. Dates are always stored as Gregorian ones.

## Back up

```shell
docker compose exec -T db pg_dump -U openproject -Fc openproject > openproject.dump
docker compose cp web:/var/openproject/assets ./assets-backup
```

Keep `.env` with it, as encrypted values cannot be read without `SECRET_KEY_BASE`.

## Update

Merge the OpenProject release you want into this branch, then rebuild. The database is migrated when it starts.

```shell
git remote add upstream https://github.com/opf/openproject.git   # once
git fetch upstream && git merge upstream/release/18.1
cd docker/persian
docker compose build web && docker compose up -d
```

Persian wording that differs from OpenProject's own translation is in `config/locales/persian/fa.yml`, so that updates of
the translation do not conflict with it.

## Known limits

- The time axis of the Gantt chart runs from left to right.
- Cost reports group by Gregorian months.
- Durations are written with Latin units, such as `16h`.
- Features of the Enterprise edition still need a license.
