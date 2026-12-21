#!/bin/sh -e

table="florin_migrations"

dbmate --no-dump-schema -d migrations --migrations-table "$table" -u "$1" up