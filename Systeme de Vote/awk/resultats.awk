# Calcul et affichage des résultats d'un vote

BEGIN {
    FS = "|"
    section = 0
    nb_propositions = 0
    nb_votants = 0
    total_voix = 0
}

# Début des propositions
/^\[PROPOSITIONS\]$/ {
    section = 1
    next
}

# Début des réponses
/^\[REPONSES\]$/ {
    section = 2
    next
}

# Enregistrement des propositions
section == 1 && /^[0-9]+\|/ {
    id = $1
    propositions[id] = substr($0, index($0, "|") + 1)
    ordre[++nb_propositions] = id
    voix[id] = 0
}

# Comptage des réponses
section == 2 && NF >= 2 {
    nb_votants++

    n = split($2, choix, ",")

    for (i = 1; i <= n; i++) {
        if (choix[i] in propositions) {
            voix[choix[i]]++
            total_voix++
        }
    }
}

# Affichage des résultats
END {
    printf "Nombre de participants : %d\n", nb_votants
    printf "Nombre total de voix   : %d\n\n", total_voix

    for (i = 1; i <= nb_propositions; i++) {
        id = ordre[i]

        if (nb_votants > 0) {
            pourcentage = voix[id] * 100 / nb_votants
        } else {
            pourcentage = 0
        }

        # Construction de l'histogramme
        barre = ""
        longueur = int(pourcentage / 5 + 0.5)

        for (j = 0; j < longueur; j++) {
            barre = barre "#"
        }

        printf "%-20s [%-20s] %d voix (%.2f%%)\n", \
            propositions[id], barre, voix[id], pourcentage
    }
}