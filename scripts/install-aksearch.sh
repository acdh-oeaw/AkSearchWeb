#!/bin/sh
set -eu

destination=$1
{
    read -r tag revision
    git clone --depth 1 --branch "$tag" https://github.com/vufind-org/vufind.git "$destination"
    test "$(git -C "$destination" rev-parse HEAD)" = "$revision"
    while read -r path repository revision; do
        url="https://biapps.arbeiterkammer.at/gitlab/open/aksearch/$repository.git"
        git clone --no-checkout --single-branch --branch aksearch-11 "$url" "$destination/$path"
        git -C "$destination/$path" merge-base --is-ancestor "$revision" origin/aksearch-11
        git -C "$destination/$path" checkout --detach "$revision"
    done
} < "$2"

# The Solr title field is analyzed. Use the same sortable field as title searches.
sed -i 's/hierarchy_sequence ASC,title ASC/hierarchy_sequence ASC,title_sort ASC/' \
    "$destination/module/VuFind/src/VuFind/RecordTab/ComponentParts.php"
