#!/usr/bin/env bash
##
# Post-assemble hook: add Claro, Olivero and Toolbar to a core without them.
#
# Drupal 12 removed these from core. NodePreviewThemesTest checks the preview
# in Claro and Olivero, and Gin needs the drupal/toolbar package, so builds on
# that core require the contrib projects instead. It runs before
# assemble-gin.sh. On other cores it changes nothing. The current working
# directory is the project root.

set -eu

if [ -d build/web/core/themes/olivero ]; then
  echo "[core-themes] Core provides Claro, Olivero and Toolbar."
  exit 0
fi

composer --working-dir=build require --dev --no-interaction --with-all-dependencies drupal/claro drupal/olivero drupal/toolbar
echo "[core-themes] Installed drupal/claro, drupal/olivero and drupal/toolbar."

# The require runs the Drupal scaffold again, which replaces index.php and
# default.settings.php, so the deprecation edits from eddy-assemble are lost.
# Apply them again, as assemble-gin.sh does.
if [ "${SYMFONY_DEPRECATIONS_HELPER:-}" = "disabled" ]; then
  line='error_reporting(E_ALL & ~E_DEPRECATED);'
  settings=build/web/sites/default/default.settings.php
  grep -qF "${line}" "${settings}" || echo "${line}" >>"${settings}"
  grep -qF "${line}" build/web/index.php || sed -i.bak "1s/^<?php/<?php ${line//&/\\&}/" build/web/index.php
  rm -f build/web/index.php.bak
  for file in "${settings}" build/web/index.php; do
    if ! grep -qF "${line}" "${file}"; then
      echo "[core-themes] Could not edit ${file}." >&2
      exit 1
    fi
  done
  echo "[core-themes] Disabled deprecation notices in functional tests again."
fi
