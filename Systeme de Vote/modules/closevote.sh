#!/bin/bash

# Permet à l'auteur de clôturer son vote
cmd_closevote() {
    local id auteur statut fichier tmp

    # Vérification de l'argument
    if [ "$#" -ne 1 ]; then
        echo "Usage : closevote <idvote|nom>"
        return 1
    fi

    (
        flock -x 201 || exit 1

        # Recherche du vote
        id=$(resolve "$1") || {
            echo "Vote introuvable : $1"
            exit 1
        }

        fichier="$DATA/votes/$id.vote"

        # Vérification de l'auteur
        auteur=$(meta_get "$id" auteur)

        if [ "$auteur" != "$USER_NAME" ]; then
            echo "Seul l'auteur peut clôturer ce vote."
            exit 1
        fi

        # Vérification du statut
        statut=$(vote_status "$id") || exit 1

        if [ "$statut" != "ouvert" ]; then
            echo "Ce vote n'est plus ouvert."
            exit 1
        fi

        # Création d'un fichier temporaire
        tmp=$(mktemp "$fichier.XXXXXX") || exit 1

        # Modification du statut
        if awk '
            /^\[PROPOSITIONS\]$/ { p=1 }

            !p && /^statut=/ {
                print "statut=clos"
                next
            }

            { print }
        ' "$fichier" > "$tmp" &&
           mv -- "$tmp" "$fichier"; then

            log_action "closevote" "$id" || echo "Erreur de journalisation." >&2
            echo "Vote $id clôturé avec succès."

        else
            rm -f -- "$tmp"
            echo "Erreur lors de la clôture."
            exit 1
        fi

    ) 201>>"$DATA/votes.lock"
}