#!/bin/bash

# Permet de créer un nouveau vote
cmd_newvote() {
    local nom question multi_rep multi fin_str fin_ts opt id
    local i
    local opts=()

    # Saisie du nom
    read -r -p "Nom du vote (sans espace) : " nom || return 1

    if ! [[ "$nom" =~ ^[A-Za-z0-9_-]+$ ]] || [[ "$nom" =~ ^[0-9]+$ ]]; then
        echo "Nom invalide."
        return 1
    fi

    if resolve "$nom" > /dev/null; then
        echo "Ce nom existe déjà."
        return 1
    fi

    # Saisie de la question
    read -r -p "Question : " question || return 1

    if [ -z "$question" ]; then
        echo "Question vide."
        return 1
    fi

    # Choix unique ou multiple
    read -r -p "Choix multiple ? (o/N) : " multi_rep || return 1

    [[ "$multi_rep" =~ ^[oOyY]$ ]] && multi=1 || multi=0

    # Saisie de la date de fin
    read -r -p "Date de fin (AAAA-MM-JJ HH:MM) : " fin_str || return 1

    fin_ts=$(date -d "$fin_str" +%s 2>/dev/null) || {
        echo "Date invalide."
        return 1
    }

    if [ "$fin_ts" -le "$(date +%s)" ]; then
        echo "La date de fin doit être dans le futur."
        return 1
    fi

    # Saisie des propositions
    echo "Propositions (minimum 2, ligne vide pour terminer) :"

    while true; do
        read -r -p "Proposition $((${#opts[@]} + 1)) : " opt || return 1

        if [ -z "$opt" ]; then
            if [ "${#opts[@]}" -ge 2 ]; then
                break
            fi

            echo "Il faut au moins deux propositions."
            continue
        fi

        opts+=("$opt")
    done

    # Création sécurisée du vote
    (
        flock -x 201 || exit 1

        # Vérification du nom sous verrou
        if resolve "$nom" > /dev/null; then
            echo "Ce nom existe déjà."
            exit 1
        fi

        # Vérification de la date sous verrou
        if [ "$fin_ts" -le "$(date +%s)" ]; then
            echo "La date de fin est dépassée."
            exit 1
        fi

        # Attribution de l'identifiant
        id=$(next_id) || {
            echo "Erreur de génération de l'identifiant."
            exit 1
        }

        # Création du fichier de vote
        {
            echo "id=$id"
            echo "nom=$nom"
            echo "auteur=$USER_NAME"
            echo "question=$question"
            echo "multi=$multi"
            echo "creation=$(date +%s)"
            echo "fin=$fin_ts"
            echo "statut=ouvert"

            echo
            echo "[PROPOSITIONS]"

            for ((i=0; i<${#opts[@]}; i++)); do
                printf '%d|%s\n' "$((i + 1))" "${opts[$i]}"
            done

            echo
            echo "[REPONSES]"

        } > "$DATA/votes/$id.vote" || {
            rm -f -- "$DATA/votes/$id.vote"
            echo "Erreur de création du vote."
            exit 1
        }

        # Mise à jour de l'index
        printf '%s|%s\n' "$id" "$nom" >> "$DATA/index" || {
            rm -f -- "$DATA/votes/$id.vote"
            echo "Erreur de mise à jour de l'index."
            exit 1
        }

        log_action "newvote" "$id" || echo "Erreur de journalisation." >&2
        echo "Vote créé : id=$id, nom=$nom"

    ) 201>>"$DATA/votes.lock"
}