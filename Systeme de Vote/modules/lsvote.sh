#!/bin/bash

# Affiche les votes et permet de les filtrer
cmd_lsvote() {
    local motif="${1:-}"
    local id nom auteur question statut
    local trouve=0

    (
        flock -s 201 || exit 1

        printf "%-5s %-20s %-15s %-10s %s\n" \
            "ID" "NOM" "AUTEUR" "STATUT" "QUESTION"

        echo "----------------------------------------------------------------"

        while IFS='|' read -r id nom; do

            [ -f "$DATA/votes/$id.vote" ] || continue

            auteur=$(meta_get "$id" auteur)
            question=$(meta_get "$id" question)
            statut=$(vote_status "$id") || continue

            # Filtrage par auteur, nom ou question
            if [[ -z "$motif" ]] ||
               [[ "$auteur" = "$motif" ]] ||
               [[ "$nom" == *"$motif"* ]] ||
               [[ "$question" == *"$motif"* ]]; then

                printf "%-5s %-20s %-15s %-10s %s\n" \
                    "$id" "$nom" "$auteur" "$statut" "$question"

                trouve=1
            fi

        done < "$DATA/index"

        if [ "$trouve" -eq 0 ]; then
            echo "Aucun vote trouvé."
        fi

    # Enregistrement dans le journal d'activité
    log_action "lsvote" "-" || echo "Erreur de journalisation." >&2
    ) 201>>"$DATA/votes.lock"
}