#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# AI-Lab — Installateur serveur Ollama + Open WebUI (Docker Compose / LXC)
# ==============================================================================

STACK_DIR="/opt/ai-stack"
GUIDE_FILE="/root/OLLAMA-GUIDE.txt"
TOTAL_STEPS=7

# Palette ANSI (désactivée automatiquement si la sortie n'est pas un terminal)
if [[ -t 1 ]]; then
    BOLD="\033[1m"
    DIM="\033[2m"
    RED="\033[0;31m"
    GREEN="\033[0;32m"
    YELLOW="\033[0;33m"
    BLUE="\033[0;34m"
    CYAN="\033[0;36m"
    NC="\033[0m"
else
    BOLD=""
    DIM=""
    RED=""
    GREEN=""
    YELLOW=""
    BLUE=""
    CYAN=""
    NC=""
fi

INSTALLED_MODELS=()

# ------------------------------------------------------------------------------
# Fonctions d'affichage
# ------------------------------------------------------------------------------
log_info()  { printf '%b➜%b %b[INFO]%b  %s\n' "${CYAN}" "${NC}" "${BOLD}" "${NC}" "$*"; }
log_ok()    { printf '%b✔%b %b[OK]%b    %s\n' "${GREEN}" "${NC}" "${BOLD}${GREEN}" "${NC}" "$*"; }
log_warn()  { printf '%b⚠%b %b[WARN]%b  %s\n' "${YELLOW}" "${NC}" "${BOLD}${YELLOW}" "${NC}" "$*" >&2; }
log_error() { printf '%b✖%b %b[ERROR]%b %s\n' "${RED}" "${NC}" "${BOLD}${RED}" "${NC}" "$*" >&2; }

print_step() {
    local current="$1"
    local total="$2"
    local title="$3"
    printf '\n%b┌──────────────────────────────────────────────────────────────────────┐%b\n' "${CYAN}" "${NC}"
    printf '%b│%b %b[%s/%s]%b %-62s %b│%b\n' "${CYAN}" "${NC}" "${BOLD}${BLUE}" "${current}" "${total}" "${NC}${BOLD}" "${title}" "${CYAN}" "${NC}"
    printf '%b└──────────────────────────────────────────────────────────────────────┘%b\n' "${CYAN}" "${NC}"
}

detect_ip() {
    local ip=""
    ip="$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for (i=1; i<=NF; i++) if ($i=="src") {print $(i+1); exit}}' || true)"
    if [[ -z "${ip}" ]]; then
        ip="$(hostname -I 2>/dev/null | awk '{print $1}' || true)"
    fi
    if [[ -z "${ip}" ]]; then
        ip="127.0.0.1"
    fi
    printf '%s' "${ip}"
}

detect_ram_mb() {
    local ram_kb=""
    ram_kb="$(awk '/^MemTotal:/ {print $2; exit}' /proc/meminfo 2>/dev/null || true)"
    if [[ -n "${ram_kb}" && "${ram_kb}" =~ ^[0-9]+$ ]]; then
        printf '%s' "$((ram_kb / 1024))"
    else
        printf 'N/A'
    fi
}

detect_cpus() {
    local cpus=""
    cpus="$(nproc 2>/dev/null || true)"
    if [[ -n "${cpus}" ]]; then
        printf '%s' "${cpus}"
    else
        printf 'N/A'
    fi
}

print_banner() {
    local ram_mb="$1"
    local cpus="$2"
    local ram_display="${ram_mb}"
    if [[ "${ram_mb}" != "N/A" ]]; then
        ram_display="${ram_mb} Mo"
    fi

    printf '\n%b' "${CYAN}"
    printf '┌──────────────────────────────────────────────────────────────────────┐\n'
    printf '│%b  AI-Lab — Installateur Ollama + Open WebUI                          %b│\n' "${BOLD}" "${NC}${CYAN}"
    printf '├──────────────────────────────────────────────────────────────────────┤\n'
    printf '%b' "${NC}"
    printf '%b│%b  Stack Docker : %-52s %b│%b\n' "${CYAN}" "${NC}" "${STACK_DIR}" "${CYAN}" "${NC}"
    printf '%b│%b  Guide root   : %-52s %b│%b\n' "${CYAN}" "${NC}" "${GUIDE_FILE}" "${CYAN}" "${NC}"
    printf '%b│%b  Ressources   : %-52s %b│%b\n' "${CYAN}" "${NC}" "${cpus} CPU  |  ${ram_display} RAM" "${CYAN}" "${NC}"
    printf '%b└──────────────────────────────────────────────────────────────────────┘%b\n' "${CYAN}" "${NC}"
}

pull_model() {
    local model_name="$1"
    local description="${2:-}"

    if [[ -n "${description}" ]]; then
        log_info "Téléchargement de ${BOLD}${model_name}${NC} (${description})..."
    else
        log_info "Téléchargement de ${BOLD}${model_name}${NC}..."
    fi
    if docker exec ollama ollama pull "${model_name}"; then
        INSTALLED_MODELS+=("${model_name}")
        log_ok "Modèle prêt : ${model_name}"
    else
        log_warn "Impossible de télécharger ${model_name} pour le moment (poursuite de l'installation)."
    fi
}

# ------------------------------------------------------------------------------
# Vérification des privilèges
# ------------------------------------------------------------------------------
if [[ "${EUID}" -ne 0 ]]; then
    log_error "Ce script doit être exécuté en tant que root (ex: sudo ./install-ai-ollama.sh)."
    exit 1
fi

RAM_MB="$(detect_ram_mb)"
CPU_COUNT="$(detect_cpus)"
print_banner "${RAM_MB}" "${CPU_COUNT}"

# ------------------------------------------------------------------------------
# [1/7] Paquets de base
# ------------------------------------------------------------------------------
print_step 1 "${TOTAL_STEPS}" "Installation des paquets de base"
export DEBIAN_FRONTEND=noninteractive
log_info "Mise à jour de la liste des paquets APT..."
apt-get update -qq
log_info "Installation de curl, ca-certificates, gnupg, iproute2, procps, jq..."
apt-get install -y -qq curl ca-certificates gnupg iproute2 procps jq
log_ok "Paquets système installés."

# ------------------------------------------------------------------------------
# [2/7] Docker Engine & Docker Compose
# ------------------------------------------------------------------------------
print_step 2 "${TOTAL_STEPS}" "Vérification et installation de Docker"
if ! command -v docker >/dev/null 2>&1; then
    log_info "Installation de Docker Engine et Docker Compose via get.docker.com..."
    curl -fsSL https://get.docker.com | sh
    log_ok "Docker installé."
else
    log_ok "Docker est déjà présent ($(docker --version 2>/dev/null || echo 'version inconnue'))."
fi

if [[ -d /run/systemd/system ]] && command -v systemctl >/dev/null 2>&1; then
    log_info "Activation du service Docker au démarrage..."
    systemctl enable --now docker >/dev/null 2>&1 || log_warn "Impossible d'activer docker via systemctl."
fi

if ! docker info >/dev/null 2>&1; then
    log_error "Le démon Docker ne répond pas."
    log_error "Si tu es dans un conteneur LXC, active le nesting sur l'hôte puis redémarre le conteneur :"
    log_error "  • LXC classique : lxc.include = /usr/share/lxc/config/nesting.conf"
    log_error "  • Proxmox VE    : pct set <ID> --features nesting=1,keyctl=1"
    exit 1
fi
log_ok "Démon Docker opérationnel."

# ------------------------------------------------------------------------------
# [3/7] Génération de la stack Docker Compose
# ------------------------------------------------------------------------------
print_step 3 "${TOTAL_STEPS}" "Création de la stack dans ${STACK_DIR}"
mkdir -p "${STACK_DIR}"

cat <<'EOF' > "${STACK_DIR}/docker-compose.yml"
services:
  ollama:
    image: ollama/ollama:latest
    container_name: ollama
    restart: unless-stopped
    ports:
      - "11434:11434"
    environment:
      - OLLAMA_HOST=0.0.0.0:11434
      - OLLAMA_KEEP_ALIVE=10m
      - OLLAMA_NUM_PARALLEL=1
    volumes:
      - ./ollama_data:/root/.ollama

  open-webui:
    image: ghcr.io/open-webui/open-webui:main
    container_name: open-webui
    restart: unless-stopped
    depends_on:
      - ollama
    ports:
      - "3000:8080"
    environment:
      - OLLAMA_BASE_URL=http://ollama:11434
      - RAG_EMBEDDING_ENGINE=ollama
      - RAG_EMBEDDING_MODEL=nomic-embed-text
      - WEBUI_AUTH=true
    volumes:
      - ./openwebui_data:/app/backend/data
EOF

log_ok "Fichier généré : ${STACK_DIR}/docker-compose.yml"

# ------------------------------------------------------------------------------
# [4/7] Démarrage des conteneurs et attente de l'API
# ------------------------------------------------------------------------------
print_step 4 "${TOTAL_STEPS}" "Démarrage des conteneurs Ollama & Open WebUI"
cd "${STACK_DIR}"
docker compose up -d

log_info "Attente de la disponibilité de l'API Ollama (max 60s)..."
api_ready=0
for i in $(seq 1 60); do
    if curl -fsS http://127.0.0.1:11434/api/tags >/dev/null 2>&1; then
        api_ready=1
        printf '\n'
        break
    fi
    printf '%b.%b' "${DIM}" "${NC}"
    sleep 1
done

if [[ "${api_ready}" -ne 1 ]]; then
    printf '\n'
    log_error "L'API Ollama n'a pas répondu au bout de 60 secondes."
    log_error "Consulte les journaux avec : cd ${STACK_DIR} && docker compose logs ollama"
    exit 1
fi
log_ok "API Ollama prête sur http://127.0.0.1:11434"

# ------------------------------------------------------------------------------
# [5/7] Téléchargement des modèles Ollama
# ------------------------------------------------------------------------------
print_step 5 "${TOTAL_STEPS}" "Téléchargement des modèles Ollama"

log_info "Modèles ultra-légers (< 1 Go RAM)..."
pull_model "smollm2:135m"       "~270 Mo — Ultra-léger, tourne sur quasiment tout (< 512 Mo RAM)"
pull_model "gemma3:270m"        "~290 Mo — Google Gemma 3 ultra-compact (< 512 Mo RAM)"
pull_model "qwen2.5:0.5b"       "~400 Mo — Très léger, rapide et bon en français (< 1 Go RAM)"
pull_model "qwen2.5-coder:0.5b" "~400 Mo — Très léger, orienté code, scripts et commandes"
pull_model "tinyllama"          "~637 Mo — Classique 1.1B très léger et rapide sur CPU"

log_info "Modèles légers polyvalents, code & raisonnement (1 – 2 Go RAM)..."
pull_model "gemma3:1b"          "~815 Mo — Google Gemma 3 1B, bon équilibre légèreté / qualité"
pull_model "qwen2.5:1.5b"       "~986 Mo — Léger, polyvalent et très à l'aise en français"
pull_model "qwen2.5-coder:1.5b" "~986 Mo — Assistant code et sysadmin léger"
pull_model "deepseek-r1:1.5b"   "~1,1 Go — Modèle de raisonnement léger"
pull_model "llama3.2:1b"        "~1,3 Go — Meta Llama 3.2 1B, rapide et pertinent"

log_info "Modèle d'embedding (RAG Open WebUI)..."
pull_model "nomic-embed-text"   "~274 Mo — Modèle d'embedding pour documents (RAG Open WebUI)"

log_info "Modèles avancés (>= 8 Go RAM)..."
pull_model "qwen2.5-coder:7b"   "~4,7 Go — Assistant code et sysadmin avancé"
pull_model "llama3.1:8b"        "~4,9 Go — Modèle généraliste avancé"

# ------------------------------------------------------------------------------
# [6/7] Génération du guide de prise en main /root/OLLAMA-GUIDE.txt
# ------------------------------------------------------------------------------
print_step 6 "${TOTAL_STEPS}" "Création du guide ${GUIDE_FILE}"

SERVER_IP="$(detect_ip)"
INSTALL_DATE="$(date '+%Y-%m-%d %H:%M:%S')"

if [[ "${#INSTALLED_MODELS[@]}" -gt 0 ]]; then
    MODELS_LIST_TXT=""
    for m in "${INSTALLED_MODELS[@]}"; do
        MODELS_LIST_TXT+="  - ${m}"$'\n'
    done
else
    MODELS_LIST_TXT="  (aucun modèle téléchargé lors de l'installation — utilise 'docker exec -it ollama ollama pull qwen2.5:0.5b')"$'\n'
fi

cat <<EOF > "${GUIDE_FILE}"
================================================================================
  AI-Lab — GUIDE DE PRISE EN MAIN OLLAMA & OPEN WEBUI
================================================================================
Généré le : ${INSTALL_DATE}

1. INFORMATIONS DU SERVEUR
--------------------------------------------------------------------------------
  • Adresse IP détectée : ${SERVER_IP}
  • API Ollama          : http://${SERVER_IP}:11434
  • Interface Open WebUI: http://${SERVER_IP}:3000
  • Dossier de la stack : ${STACK_DIR}

  Modèles installés lors du déploiement :
${MODELS_LIST_TXT}
2. RÉPERTOIRES & FICHIERS IMPORTANTS
--------------------------------------------------------------------------------
  Sur ce serveur :
  • ${STACK_DIR}/
      Dossier principal de la stack Docker Compose.
  • ${STACK_DIR}/docker-compose.yml
      Définition des deux services (ollama sur :11434, open-webui sur :3000),
      variables d'environnement et montage des volumes.
  • ${STACK_DIR}/ollama_data/
      Stockage persistant des modèles téléchargés (/root/.ollama du conteneur).
  • ${STACK_DIR}/openwebui_data/
      Base de données, comptes utilisateurs, historiques et documents RAG
      d'Open WebUI (/app/backend/data du conteneur).
  • ${GUIDE_FILE}
      Ce guide de référence rapide.

  Côté poste client (si tu utilises le client CLI "ai") :
  • /usr/local/bin/ai               Exécutable du client CLI
  • ~/.config/ai-cli/config         URL du serveur, modèle actif et nom LXC
  • ~/.local/share/ai-cli/ai-cli.log Journal d'activité du client

3. GÉRER LA STACK DOCKER COMPOSE
--------------------------------------------------------------------------------
  Se placer dans le dossier de la stack :
    cd ${STACK_DIR}

  Commandes courantes :
    docker compose ps                 # Voir l'état des conteneurs
    docker compose logs -f            # Voir tous les logs en direct
    docker compose logs -f ollama     # Logs d'Ollama uniquement
    docker compose restart            # Redémarrer les services
    docker compose stop               # Mettre en pause (conserve les conteneurs)
    docker compose start              # Reprendre après un stop
    docker compose down               # Arrêter et supprimer les conteneurs (données gardées)
    docker compose up -d              # Démarrer ou appliquer une modif de docker-compose.yml

  Mettre à jour Ollama et Open WebUI :
    cd ${STACK_DIR}
    docker compose pull && docker compose up -d && docker image prune -f

4. UTILISER OLLAMA EN LIGNE DE COMMANDE
--------------------------------------------------------------------------------
  docker exec -it ollama ollama list                # Lister les modèles installés
  docker exec -it ollama ollama ps                  # Voir les modèles chargés en RAM
  docker exec -it ollama ollama run qwen2.5:0.5b    # Discuter directement dans le terminal
  docker exec -it ollama ollama run smollm2:135m    # Tester le modèle ultra-léger
  docker exec -it ollama ollama pull qwen2.5:3b      # Télécharger un autre modèle
  docker exec -it ollama ollama rm <modele>         # Supprimer un modèle inutile

  Astuce pratique (raccourci "ollama" dans le shell root) :
    echo "alias ollama='docker exec -it ollama ollama'" >> /root/.bashrc
    source /root/.bashrc

  Repères de modèles selon ta RAM disponible :
    • < 2 Go RAM    : smollm2:135m, gemma3:270m, qwen2.5:0.5b, qwen2.5-coder:0.5b, tinyllama
    • 2 – 4 Go RAM  : gemma3:1b, qwen2.5:1.5b, qwen2.5-coder:1.5b, deepseek-r1:1.5b, llama3.2:1b
    • 4 – 8 Go RAM  : qwen2.5:3b, llama3.2:3b, phi3:mini
    • 8 – 16 Go RAM : qwen2.5-coder:7b, llama3.1:8b, mistral:7b

5. PRISE EN MAIN D'OPEN WEBUI (INTERFACE WEB)
--------------------------------------------------------------------------------
  1) Ouvre dans ton navigateur : http://${SERVER_IP}:3000
  2) Crée un compte : le PREMIER compte créé devient automatiquement admin.
  3) Sélectionne un modèle en haut à gauche (ex: qwen2.5:0.5b).
  4) Pour interroger des documents (PDF/TXT), glisse un fichier dans le chat :
     Open WebUI utilise automatiquement nomic-embed-text pour l'indexation RAG.

6. TESTER L'API HTTP (CURL & COMPATIBILITÉ OPENAI)
--------------------------------------------------------------------------------
  Lister les modèles disponibles :
    curl -s http://${SERVER_IP}:11434/api/tags | jq '.models[].name'

  Générer une réponse simple :
    curl -s http://${SERVER_IP}:11434/api/generate -d '{
      "model": "qwen2.5:0.5b",
      "prompt": "Donne la commande Linux pour afficher l espace disque.",
      "stream": false
    }' | jq -r '.response'

  API compatible OpenAI (pour outils tiers / IDE) :
    • Base URL : http://${SERVER_IP}:11434/v1
    • Clé API  : ollama (valeur factice)

7. PRISE EN MAIN DU CLIENT CLI "ai"
--------------------------------------------------------------------------------
  1) Avant d'installer le script "ai" sur ton poste client (ou sur ce serveur),
     édite les lignes en haut du fichier "ai" :
       OLLAMA_URL="http://${SERVER_IP}:11434"
       MODEL="qwen2.5:0.5b"
       USE_LXC=1   # 1 = serveur LXC (active /lxc), 0 = masque /lxc
       LXC_NAME="<nom-de-ton-conteneur-lxc>"

  2) Installe la commande globalement :
       sudo install -m 755 ai /usr/local/bin/ai

  3) Utilisation interactive :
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

  4) Utilisation directe (one-shot & pipes) :
       ai "Comment vérifier les ports ouverts sous Linux ?"
       journalctl -n 30 | ai "Identifie les erreurs critiques"
       ai "Audite ce script" < ~/mon_script.sh

8. SAUVEGARDE, SÉCURITÉ & DÉPANNAGE
--------------------------------------------------------------------------------
  Sauvegarde complète de la stack :
    cd ${STACK_DIR} && docker compose stop
    tar czf /root/ai-stack-\$(date +%F).tar.gz -C /opt ai-stack
    docker compose start

  Sécurité :
    • L'API Ollama (:11434) n'a pas d'authentification native : ne l'expose
      jamais directement sur Internet. Utilise un VPN (WireGuard) ou un tunnel
      SSH : ssh -L 11434:127.0.0.1:11434 root@${SERVER_IP}
    • Garde WEBUI_AUTH=true dans docker-compose.yml et crée le compte admin
      dès la fin de l'installation.

  Dépannage rapide :
    • Conteneur ne démarre pas en LXC -> vérifier le nesting sur l'hôte LXC.
    • Port 11434 injoignable          -> cd ${STACK_DIR} && docker compose ps
    • Réponses lentes / OOM           -> vérifier 'free -h' et préférer un
                                         modèle plus petit (smollm2:135m / 0.5b).
================================================================================
EOF

chmod 600 "${GUIDE_FILE}"
log_ok "Guide de prise en main créé : ${GUIDE_FILE}"

# ------------------------------------------------------------------------------
# [7/7] Récapitulatif final
# ------------------------------------------------------------------------------
print_step 7 "${TOTAL_STEPS}" "Installation terminée"

printf '\n%b' "${GREEN}"
printf '┌──────────────────────────────────────────────────────────────────────┐\n'
printf '│%b  ✔  DÉPLOIEMENT AI-LAB TERMINÉ AVEC SUCCÈS                           %b│\n' "${BOLD}" "${NC}${GREEN}"
printf '├──────────────────────────────────────────────────────────────────────┤\n'
printf '%b' "${NC}"
printf '%b│%b  API Ollama   : %-52s %b│%b\n' "${GREEN}" "${NC}" "http://${SERVER_IP}:11434" "${GREEN}" "${NC}"
printf '%b│%b  Open WebUI   : %-52s %b│%b\n' "${GREEN}" "${NC}" "http://${SERVER_IP}:3000" "${GREEN}" "${NC}"
printf '%b│%b  Stack Docker : %-52s %b│%b\n' "${GREEN}" "${NC}" "${STACK_DIR}" "${GREEN}" "${NC}"
printf '%b│%b  Guide root   : %-52s %b│%b\n' "${GREEN}" "${NC}" "${GUIDE_FILE}" "${GREEN}" "${NC}"
printf '%b├──────────────────────────────────────────────────────────────────────┤%b\n' "${GREEN}" "${NC}"
printf '%b│%b  %bModèles installés :%b                                                 %b│%b\n' "${GREEN}" "${NC}" "${BOLD}" "${NC}" "${GREEN}" "${NC}"
if [[ "${#INSTALLED_MODELS[@]}" -gt 0 ]]; then
    for m in "${INSTALLED_MODELS[@]}"; do
        printf '%b│%b    • %-63s %b│%b\n' "${GREEN}" "${NC}" "${m}" "${GREEN}" "${NC}"
    done
else
    printf '%b│%b    • %-63s %b│%b\n' "${GREEN}" "${NC}" "(aucun modèle téléchargé)" "${GREEN}" "${NC}"
fi
printf '%b├──────────────────────────────────────────────────────────────────────┤%b\n' "${GREEN}" "${NC}"
printf '%b│%b  %bProchaines étapes :%b                                                 %b│%b\n' "${GREEN}" "${NC}" "${BOLD}" "${NC}" "${GREEN}" "${NC}"
printf '%b│%b    1. Lire le guide   : %-44s %b│%b\n' "${GREEN}" "${NC}" "less ${GUIDE_FILE}" "${GREEN}" "${NC}"
printf '%b│%b    2. Configurer "ai" : %-44s %b│%b\n' "${GREEN}" "${NC}" "OLLAMA_URL, MODEL et LXC_NAME" "${GREEN}" "${NC}"
printf '%b│%b    3. Installer "ai"  : %-44s %b│%b\n' "${GREEN}" "${NC}" "sudo install -m 755 ai /usr/local/bin/ai" "${GREEN}" "${NC}"
printf '%b└──────────────────────────────────────────────────────────────────────┘%b\n\n' "${GREEN}" "${NC}"

echo "modifiez les premières variables dans ia avant de le déployer !"
