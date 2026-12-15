# Calcul des statistiques à partir du journal d'activité

BEGIN {
    FS = "|"
    total_actions = 0
}

# Filtrage par période
$1 < debut || $1 > fin {
    next
}

# Filtrage par identifiant de vote
type == "vote" && $4 != cible {
    next
}

# Filtrage par utilisateur
type == "user" && $2 != cible {
    next
}

# Comptage des actions
NF == 4 {
    total_actions++
    commandes[$3]++
    utilisateurs[$2] = 1

    if ($4 != "-") {
        votes[$4] = 1
    }
}

END {
    nb_utilisateurs = 0
    nb_votes = 0

    for (u in utilisateurs) {
        nb_utilisateurs++
    }

    for (v in votes) {
        nb_votes++
    }

    print "Nombre total d'actions : " total_actions
    print "Nombre d'utilisateurs : " nb_utilisateurs
    print "Nombre de votes concernés : " nb_votes

    print ""
    print "Répartition des actions :"

    for (c in commandes) {
        print c " : " commandes[c]
    }
}
