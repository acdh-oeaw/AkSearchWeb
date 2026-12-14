# VuFind 11 deployment

The production Compose file runs the VuFind 11 PHP 8.2 web image with its matching Solr image and a MariaDB 10.11 database. Compose volumes use the `aksearch-vufind11-prod` project name by default, separate from the isolated development stack.

Create the populated environment file on the deployment host, outside this checkout. Start from `.env.vufind11.prod.example`, set unique database credentials and the production Alma and De Gruyter credentials, and add proxy values if the host requires them. Do not commit the populated file or place credentials in `local/` configuration.

Validate the environment and start the services with:

```sh
docker compose --env-file /etc/aksearch/vufind11.env -f docker-compose.yaml config --quiet
docker compose --env-file /etc/aksearch/vufind11.env -f docker-compose.yaml up -d
```

Check startup with `docker compose --env-file /etc/aksearch/vufind11.env -f docker-compose.yaml logs -f web`. Stop the deployment with `docker compose --env-file /etc/aksearch/vufind11.env -f docker-compose.yaml down`; omit `-v` to retain the indexes, database, thumbnails, and harvests. Keep the existing production deployment and its data available until staging acceptance and production checks pass.

The `vufind11` workflow builds the image. Publication is a separate release step. Deploy only after that workflow has completed successfully and the staging instance has passed the record, holdings, search, and harvest checks listed in the migration plan.

## Stage the upgrade

Back up the VuFind 10 database and restore a copy into the isolated VuFind 11
MariaDB instance. Run the VuFind database upgrade against the copy and confirm
that accounts, lists, and saved searches still work. Initialize new Solr 9
cores and rebuild them from harvested MARC records. Rebuild alphabetical
browse with VuFind's index-alphabetic-browse script using the existing
OEAW topic and Dewey fields.

Record database upgrade and reindex durations before planning the cutover.
Keep the VuFind 10 database and index available. If validation fails after
cutover, route traffic back to the VuFind 10 stack with its own data stores.
