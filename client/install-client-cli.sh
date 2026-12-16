#!/bin/bash

if [[ "${EUID}" -ne 0 ]]; then
    log_error "Ce script doit être exécuté en tant que root (ex: sudo ./install-client-cli.sh)."
    exit 1
fi

mv ai /usr/local/bin
chmod +x /usr/local/bin/ai

echo "
PRISE EN MAIN DU CLIENT CLI "ai"
--------------------------------------------------------------------------------
  1) Avant d'executer le script "ai" sur ton poste client (ou sur ce serveur),
     édite les lignes en haut du fichier "ai" dans /usr/local/bin :
       OLLAMA_URL="http://${SERVER_IP}:11434"
       MODEL="qwen2.5:0.5b"
       USE_LXC=1   # 1 = serveur LXC (active /lxc), 0 = masque /lxc
       LXC_NAME="<nom-de-ton-conteneur-lxc>"

  2) Utilisation interactive :
       ai
     Commandes slash disponibles dans le chat :
       /help    Afficher le manuel complet
       /menu    Ouvrir le menu numéroté
       /model   Changer de modèle actif (sauvegardé dans ~/.config/ai-cli/config)
       /ip      Changer l'URL du serveur Ollama
       /file    Analyser un fichier local (script, log, config...)
       /cmd     Exécuter une commande locale et envoyer la sortie à l'IA
       /ps      Voir les modèles chargés en RAM sur le serveur
       /pull    Télécharger un nouveau modèle sur le serveur
       /lxc     Piloter le conteneur LXC (démarrer, arrêter, shell, mise à jour)
       /clear   Réinitialiser la conversation en cours
       /quit    Quitter

  3) Utilisation directe (one-shot & pipes) :
       ai "Comment vérifier les ports ouverts sous Linux ?"
       journalctl -n 30 | ai "Identifie les erreurs critiques"
       ai "Audite ce script" < ~/mon_script.sh
"

