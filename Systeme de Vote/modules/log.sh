#!/bin/bash

# Enregistre une action dans le journal d'activité
# log_action <commande> <idvote>
log_action() {
    local commande="$1"
    local id="${2:--}"
    local timestamp

    timestamp=$(date +%s) || return 1

    (
        flock -x 202 || exit 1

        printf '%s|%s|%s|%s\n' \
            "$timestamp" \
            "$USER_NAME" \
            "$commande" \
            "$id" >> "$DATA/logs/activity.log"

    ) 202>>"$DATA/logs/activity.lock"
}