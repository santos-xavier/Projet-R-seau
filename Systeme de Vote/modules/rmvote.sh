#!/bin/bash

# Permet à l'auteur de supprimer un vote après confirmation
cmd_rmvote() {
    local id auteur fichier confirmation tmp_index

    # Vérification des arguments
    if [ "$#" -ne 1 ]; then
        echo "Usage : rmvote <idvote|nom>"
        return 1
    fi

    # Recherche du vote
    id=$(resolve "$1") || {
        echo "Vote introuvable : $1"
        return 1
    }

    fichier="$DATA/votes/$id.vote"

    # Vérification de l'auteur
    auteur=$(meta_get "$id" auteur)

    if [ "$auteur" != "$USER_NAME" ]; then
        echo "Seul l'auteur peut supprimer ce vote."
        return 1
    fi

    # Confirmation de la suppression
    read -r -p "Supprimer définitivement le vote $id ? (o/N) : " confirmation || return 1

    if ! [[ "$confirmation" =~ ^[oO]$ ]]; then
        echo "Suppression annulée."
        return 0
    fi

    # Suppression sécurisée
    (
        flock -x 201 || exit 1

        # Vérifier que le vote existe toujours
        if [ ! -f "$fichier" ]; then
            echo "Ce vote n'existe plus."
            exit 1
        fi

        # Vérifier à nouveau l'auteur
        if [ "$(meta_get "$id" auteur)" != "$USER_NAME" ]; then
            echo "Suppression non autorisée."
            exit 1
        fi

        # Préparation du nouvel index
        tmp_index=$(mktemp "$DATA/index.XXXXXX") || exit 1

        if ! awk -F'|' -v id="$id" '
            $1 != id { print }
        ' "$DATA/index" > "$tmp_index"; then
            rm -f -- "$tmp_index"
            exit 1
        fi

        # Suppression du fichier de vote
        if ! rm -- "$fichier"; then
            rm -f -- "$tmp_index"
            echo "Erreur de suppression."
            exit 1
        fi

        # Actualisation de l'index
        if ! mv -- "$tmp_index" "$DATA/index"; then
            rm -f -- "$tmp_index"
            echo "Erreur de mise à jour de l'index."
            exit 1
        fi

        log_action "rmvote" "$id" || echo "Erreur de journalisation." >&2
        echo "Vote $id supprimé avec succès."

    ) 201>>"$DATA/votes.lock"
}