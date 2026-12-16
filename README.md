# AI-Lab V1.0

![Version](https://img.shields.io/badge/version-1.0.0-blue.svg)
![Status](https://img.shields.io/badge/status-Libre-orange)
![Bash](https://img.shields.io/badge/BASH-4EAA25)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED)
![Ollama](https://img.shields.io/badge/Ollama-LLM_local-black)
![LXC](https://img.shields.io/badge/LXC-compatible-success)

![Debian](https://img.shields.io/badge/Debian-success)
![Ubuntu](https://img.shields.io/badge/Ubuntu-success)

Bienvenue sur **AI-Lab** !

**AI-Lab** est une solution complète pour héberger **sa propre IA en local** : un script d'installation automatisé (`server/install-ai-ollama.sh`) qui déploie un serveur **Ollama + Open WebUI** sous **Docker Compose** (idéalement dans un conteneur **LXC**), accompagné d'**AI-CLI** (`client/ai`, installé via `client/install-client-cli.sh`), un client en ligne de commande en **Bash pur** pour discuter avec ce serveur, analyser des logs, des fichiers ou des commandes directement depuis le terminal.

---

## Présentation

Le dépôt se compose de quatre scripts répartis en deux dossiers (`server/` et `client/`) :

| Composant                        | Où ?                                              | Rôle                                                                                                                                                                                                             |
| :------------------------------- | :------------------------------------------------ | :--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `server/install-ai-ollama.sh`    | Sur le **serveur IA** (LXC / VM / machine dédiée) | Installe les prérequis, Docker + Compose, génère la stack `/opt/ai-stack`, télécharge les modèles (ultra-légers, légers 1B/1.5B, embedding et 7B/8B) puis rédige `/root/OLLAMA-GUIDE.txt`                        |
| `client/ai` (AI-CLI)             | Sur ton **poste client** (ou le serveur)          | Interface terminal interactive et one-shot pour discuter avec Ollama, analyser fichiers/commandes et piloter le conteneur LXC (optionnel via `USE_LXC=1`)                                                        |
| `client/install-client-cli.sh`   | Sur ton **poste client**                          | Installe `ai` dans `/usr/local/bin/ai` (en `root` / `sudo`), le rend exécutable et affiche le récapitulatif de prise en main                                                                                     |
| `client/uninstall-client-cli.sh` | Sur ton **poste client**                          | Désinstalle `/usr/local/bin/ai`, sa configuration (`~/.config/ai-cli/config` et `/home/*/.config/ai-cli/config`) et son journal (`~/.local/share/ai-cli/ai-cli.log` et `/home/*/.local/share/ai-cli/ai-cli.log`) (en `root` / `sudo`) |

```text
AI-Lab/
├── server/
│   └── install-ai-ollama.sh      # Déploiement du serveur Ollama + Open WebUI
├── client/
│   ├── ai                        # Client CLI AI-CLI
│   ├── install-client-cli.sh     # Installation de ai dans /usr/local/bin/ai
│   └── uninstall-client-cli.sh   # Désinstallation de ai, config et logs
└── README.md
```

Le tout est **libre**, **sans dépendance lourde**, **100 % local** (aucune donnée envoyée sur Internet) et **personnalisable**.

---

## Architecture

```
 ┌──────────────── Poste client ─────────────────┐
 │                                               │
 │   ai  (AI-CLI)          Navigateur web        │
 │     │                        │                │
 └─────┼────────────────────────┼────────────────┘
       │ HTTP :11434            │ HTTP :3000
       ▼                        ▼
 ┌──────────── Serveur IA (LXC "ai-lab" - ex. 10.0.3.50) ────────────┐
 │                                                                   │
 │   Docker Compose  (/opt/ai-stack)                                 │
 │   ┌─────────────────────┐        ┌──────────────────────────┐     │
 │   │  ollama             │◄───────│  open-webui              │     │
 │   │  API LLM  :11434    │ réseau │  Interface web  :3000    │     │
 │   │  ./ollama_data      │ docker │  ./openwebui_data        │     │
 │   └─────────────────────┘        └──────────────────────────┘     │
 │                                                                   │
 │   /root/OLLAMA-GUIDE.txt   ← guide de prise en main généré        │
 └───────────────────────────────────────────────────────────────────┘
```

---

## Fonctionnalités

### 1. Installateur serveur (`server/install-ai-ollama.sh`)

- **Interface terminal soignée**
  - Bannière d'accueil affichant les répertoires cibles et les ressources détectées (CPU et RAM)
  - Progression claire en **7 étapes** encadrées avec journaux colorés (`[INFO]`, `[OK]`, `[WARN]`, `[ERROR]`)
  - Désactivation automatique des séquences ANSI hors terminal interactif

- **Installation des dépendances et de Docker**
  - Installation des paquets système (`curl`, `ca-certificates`, `gnupg`, `iproute2`, `procps`, `jq`)
  - Installation automatique de **Docker Engine + Docker Compose** via `https://get.docker.com` si absent
  - Activation de Docker au démarrage via `systemctl enable --now docker` (si systemd est actif)
  - Vérification du démon Docker avec rappel de la configuration **nesting LXC** en cas d'échec

- **Déploiement de la stack `/opt/ai-stack`**
  - Génération de `/opt/ai-stack/docker-compose.yml` avec `ollama` (port `11434`) et `open-webui` (port `3000`, `WEBUI_AUTH=true`)
  - Démarrage avec `docker compose up -d` et attente active de l'API Ollama (`http://127.0.0.1:11434/api/tags`, jusqu'à 60 s)

- **Modèles prêts à l'emploi**
  - Téléchargement automatique de **modèles ultra-légers** (`smollm2:135m`, `gemma3:270m`, `qwen2.5:0.5b`, `qwen2.5-coder:0.5b`, `tinyllama`) capables de tourner sur quasiment n'importe quelle machine
  - Téléchargement automatique de **modèles légers polyvalents, code & raisonnement** (`gemma3:1b`, `qwen2.5:1.5b`, `qwen2.5-coder:1.5b`, `deepseek-r1:1.5b`, `llama3.2:1b`)
  - Modèle d'embedding `nomic-embed-text` pour interroger des documents (RAG Open WebUI) et modèles avancés (`qwen2.5-coder:7b`, `llama3.1:8b`)

- **Documentation générée dans `/root`**
  - Création automatique de `/root/OLLAMA-GUIDE.txt` (`chmod 600`) avec l'IP détectée du serveur, les URL d'accès, l'explication de chaque répertoire, les commandes Docker / Ollama et la prise en main d'Open WebUI et du client `ai`

### 2. Client AI-CLI (`client/ai`)

- **Mode interactif (REPL)** : historique de conversation actif (`/api/chat`), affichage en streaming et commandes `/slash`.
- **Mode One-Shot & Pipes** : utilisable directement dans un pipeline Bash (`journalctl | ai "..."`, redirection `< fichier`).
- **Sélection dynamique** : changement de modèle Ollama (`/model`) et d'adresse IP/URL serveur (`/ip`) avec sauvegarde persistante dans `~/.config/ai-cli/config`.
- **Analyse locale** : lecture de fichiers (`/file`) et exécution de commandes shell avec envoi de la sortie à l'IA (`/cmd`).
- **Pilotage LXC intégré** : sous-menu dédié (`/lxc`) pour démarrer/arrêter le conteneur, consulter son état/RAM, mettre à jour la stack Docker, recompiler un `Modelfile` ou ouvrir un shell root (optionnel et masqué par défaut avec `USE_LXC=0`, activable en passant `USE_LXC=1` dans le script `ai`).
- **Vérification des prérequis** : contrôle automatique des dépendances au démarrage (`curl`, `jq`, etc.) avec commande d'installation adaptée (`pacman`, `apt-get`, `dnf`).

---

## Prérequis

### Serveur IA

| Élément    | Minimum                                                         | Conseillé                             |
| :--------- | :-------------------------------------------------------------- | :------------------------------------ |
| **OS**     | Debian / Ubuntu (paquets APT)                                   | Debian 12 / 13, Ubuntu 24.04          |
| **Droits** | `root` (ou `sudo`)                                              | —                                     |
| **RAM**    | 1 Go (modèles ultra-légers `135m` / `0.5b`)                     | 8 Go et plus pour les modèles 7B / 8B |
| **Disque** | 20 Go libres (images Docker + l'ensemble des modèles installés) | 30 Go et plus                         |
| **CPU**    | x86_64 ou arm64                                                 | Support AVX2                          |
| **Réseau** | Accès Internet pendant l'installation                           | —                                     |

### Spécificité LXC : activer le nesting

Docker dans un conteneur LXC nécessite le **nesting**. À faire **sur l'hôte**, conteneur arrêté :

**LXC classique** (`lxc-start`, ex. conteneur `ai-lab`) — dans `/var/lib/lxc/ai-lab/config` :

```bash
lxc.include = /usr/share/lxc/config/nesting.conf
# Pour un conteneur non privilégié, si nécessaire :
lxc.apparmor.allow_nesting = 1
```

**Proxmox VE** :

```bash
pct set <ID> --features nesting=1,keyctl=1
```

Puis redémarre le conteneur :

```bash
sudo lxc-stop -n ai-lab && sudo lxc-start -n ai-lab
```

### Poste client (AI-CLI)

- **Bash** `>= 4.0`, `curl`, `jq`
- Utilitaires POSIX standard (`mktemp`, `tee`, `date`, `clear`, `cat`, `mv`, `rm`)
- _(Optionnel, pour `/lxc`)_ `sudo` et les outils LXC (`lxc-start`, `lxc-stop`, `lxc-ls`, `lxc-info`, `lxc-attach`)

---

## Installation du serveur IA

### 1. Téléchargement

Sur le serveur (dans le conteneur LXC par exemple) :

```bash
apt update && apt install -y git
git clone https://github.com/nathanlempereur/AI-Lab.git
cd AI-Lab
```

> Sans `git`, il suffit de copier `server/install-ai-ollama.sh` (et `client/ai` si tu veux aussi la commande sur le serveur) :
> `scp server/install-ai-ollama.sh client/ai root@10.0.3.50:/root/`

### 2. Lancement

```bash
cd server
chmod +x install-ai-ollama.sh
sudo ./install-ai-ollama.sh
```

### 3. Étapes réalisées par le script

```text
[1/7] Installation des paquets de base          (curl, ca-certificates, gnupg, iproute2, procps, jq)
[2/7] Vérification et installation de Docker    (get.docker.com + systemctl enable --now)
[3/7] Création de la stack dans /opt/ai-stack   (docker-compose.yml)
[4/7] Démarrage des conteneurs                  (docker compose up -d + attente API Ollama)
[5/7] Téléchargement des modèles Ollama         (ultra-légers, légers 1B/1.5B, embedding, 7B/8B)
[6/7] Création du guide                         (/root/OLLAMA-GUIDE.txt)
[7/7] Récapitulatif final                       (URLs, modèles installés, prochaines étapes)
```

---

## Modèles installés

### Modèles ultra-légers (`< 1 Go` RAM)

Ces modèles ont été choisis pour fonctionner de manière fluide même sur de très petites configurations (petite VM, conteneur LXC modeste, vieux CPU) :

| Modèle               | Poids approx. | Rôle                                                             |
| :------------------- | :------------ | :--------------------------------------------------------------- |
| `smollm2:135m`       | ~270 Mo       | Ultra-léger, tourne sur quasiment toute machine (`< 512 Mo` RAM) |
| `gemma3:270m`        | ~290 Mo       | Google Gemma 3 ultra-compact (`< 512 Mo` RAM)                    |
| `qwen2.5:0.5b`       | ~400 Mo       | Très léger, rapide et efficace en français (`< 1 Go` RAM)        |
| `qwen2.5-coder:0.5b` | ~400 Mo       | Très léger, spécialisé code, scripts et commandes système        |
| `tinyllama`          | ~637 Mo       | Classique 1.1B très léger et rapide sur CPU                      |

### Modèles légers polyvalents, code & raisonnement (`1 – 2 Go` RAM)

| Modèle               | Poids approx. | Rôle                                                |
| :------------------- | :------------ | :-------------------------------------------------- |
| `gemma3:1b`          | ~815 Mo       | Google Gemma 3 1B, bon équilibre légèreté / qualité |
| `qwen2.5:1.5b`       | ~986 Mo       | Léger, polyvalent et très à l'aise en français      |
| `qwen2.5-coder:1.5b` | ~986 Mo       | Assistant code et sysadmin léger                    |
| `deepseek-r1:1.5b`   | ~1,1 Go       | Modèle de raisonnement léger                        |
| `llama3.2:1b`        | ~1,3 Go       | Meta Llama 3.2 1B, rapide et pertinent              |

### Modèle d'embedding (RAG Open WebUI)

| Modèle             | Poids approx. | Rôle                                                                          |
| :----------------- | :------------ | :---------------------------------------------------------------------------- |
| `nomic-embed-text` | ~274 Mo       | Modèle d'embedding utilisé par Open WebUI pour interroger des documents (RAG) |

### Modèles avancés (`>= 8 Go` RAM)

| Modèle             | Poids approx. | Rôle                                                      |
| :----------------- | :------------ | :-------------------------------------------------------- |
| `qwen2.5-coder:7b` | ~4,7 Go       | Assistant avancé pour le code et l'administration système |
| `llama3.1:8b`      | ~4,9 Go       | Modèle généraliste polyvalent avancé                      |

### Repères selon ta RAM disponible

| RAM libre       | Modèles conseillés                                                                   |
| :-------------- | :----------------------------------------------------------------------------------- |
| `< 2 Go`        | `smollm2:135m`, `gemma3:270m`, `qwen2.5:0.5b`, `qwen2.5-coder:0.5b`, `tinyllama`     |
| `2 – 4 Go`      | `gemma3:1b`, `qwen2.5:1.5b`, `qwen2.5-coder:1.5b`, `deepseek-r1:1.5b`, `llama3.2:1b` |
| `4 – 8 Go`      | `qwen2.5:3b`, `llama3.2:3b`, `phi3:mini`                                             |
| `8 – 16 Go`     | `qwen2.5-coder:7b`, `llama3.1:8b`, `mistral:7b`                                      |
| `> 16 Go / GPU` | `gemma3:12b`, `qwen2.5:14b`, `deepseek-r1:14b`                                       |

Pour ajouter un autre modèle à tout moment :

```bash
docker exec -it ollama ollama pull qwen2.5:3b
```

---

## Fichiers installés sur le serveur

```text
├── /opt/ai-stack/
│   ├── docker-compose.yml        # Définition des conteneurs ollama et open-webui
│   ├── ollama_data/              # Modèles téléchargés (/root/.ollama dans le conteneur)
│   └── openwebui_data/           # Comptes, conversations et documents Open WebUI
│
└── /root/
    └── OLLAMA-GUIDE.txt          # Guide de prise en main généré (chmod 600)
```

---

## Le guide `/root/OLLAMA-GUIDE.txt`

Créé automatiquement dans `/root` à la fin de l'installation avec l'IP détectée du serveur et la liste exacte des modèles installés, il regroupe en un seul fichier tout le nécessaire pour prendre la main :

1. **Informations du serveur** (IP, URL API `:11434`, URL Open WebUI `:3000`, modèles installés)
2. **Répertoires & fichiers importants** (serveur `/opt/ai-stack` + poste client `ai`)
3. **Gestion de la stack Docker Compose** (`ps`, `logs`, `restart`, `stop`, `start`, `down`, `up -d`, mise à jour)
4. **Commandes Ollama en ligne de commande** (`list`, `ps`, `run`, `pull`, `rm`, alias pratique, repères RAM)
5. **Prise en main d'Open WebUI** (création du 1er compte admin, sélection du modèle, RAG)
6. **Test de l'API HTTP avec `curl`** (`/api/tags`, `/api/generate`, compatibilité OpenAI `/v1`)
7. **Prise en main du client CLI `ai`** (configuration, installation dans `/usr/local/bin/ai`, commandes slash, one-shot/pipes)
8. **Sauvegarde, sécurité et dépannage**

```bash
less /root/OLLAMA-GUIDE.txt
```

---

## Configuration de la stack (`/opt/ai-stack/docker-compose.yml`)

La stack générée par `server/install-ai-ollama.sh` configure les variables suivantes directement dans `/opt/ai-stack/docker-compose.yml` :

| Service      | Variable               | Valeur par défaut     | Rôle                                                   |
| :----------- | :--------------------- | :-------------------- | :----------------------------------------------------- |
| `ollama`     | `OLLAMA_HOST`          | `0.0.0.0:11434`       | Écoute de l'API sur toutes les interfaces du conteneur |
| `ollama`     | `OLLAMA_KEEP_ALIVE`    | `10m`                 | Durée de maintien d'un modèle en RAM (`-1` = infini)   |
| `ollama`     | `OLLAMA_NUM_PARALLEL`  | `1`                   | Nombre de requêtes traitées en parallèle               |
| `open-webui` | `OLLAMA_BASE_URL`      | `http://ollama:11434` | URL interne vers le conteneur Ollama                   |
| `open-webui` | `RAG_EMBEDDING_ENGINE` | `ollama`              | Moteur utilisé pour l'indexation de documents          |
| `open-webui` | `RAG_EMBEDDING_MODEL`  | `nomic-embed-text`    | Modèle d'embedding pour le RAG                         |
| `open-webui` | `WEBUI_AUTH`           | `true`                | Authentification obligatoire sur l'interface web       |

Pour modifier un paramètre (ou restreindre un port publié à une IP précise, ex. `127.0.0.1:11434:11434`) :

```bash
nano /opt/ai-stack/docker-compose.yml
cd /opt/ai-stack && docker compose up -d
```

---

## Open WebUI

1. Ouvre `http://<IP-du-serveur>:3000` dans un navigateur.
2. Crée un compte : **le premier compte créé devient administrateur**.
3. Choisis un modèle (`qwen2.5:0.5b`, `smollm2:135m`, etc.) en haut de la conversation.
4. Glisse un fichier PDF / TXT dans le chat pour l'interroger (RAG via `nomic-embed-text`).

Administration : _Avatar → Panneau d'administration → Paramètres_ (connexions, modèles, utilisateurs).

---

## Installation du client AI-CLI

Sur ton poste client (ou sur le serveur) :

1. Renseigne les variables par défaut en haut du fichier `client/ai` (ou `/usr/local/bin/ai` une fois installé). Par défaut dans `client/ai`, `OLLAMA_URL="http://10.0.3.50:11434"`, `MODEL=""` est vide, `USE_LXC=0` (masque `/lxc` par défaut ; passer à `1` pour un serveur LXC) et `LXC_NAME="[nom du conteneurs]"` est un texte indicatif :

```bash
OLLAMA_URL="http://10.0.3.50:11434"
MODEL="qwen2.5:0.5b"
USE_LXC=1   # 1 = serveur LXC (active /lxc), 0 = autre serveur (masque /lxc)
LXC_NAME="ai-lab"
```

2. Installe la commande dans `/usr/local/bin/ai` (le script déplace `ai` vers `/usr/local/bin/ai`, lui donne les droits d'exécution et affiche l'aide de démarrage) :

```bash
cd client
chmod +x install-client-cli.sh
sudo ./install-client-cli.sh
```

3. Vérifie l'installation :

```bash
ai --help
```

> Tu peux aussi définir ou modifier `OLLAMA_URL`, `MODEL` et `LXC_NAME` au premier lancement depuis l'interface interactive avec `/model`, `/ip` et `/lxc` (`[7]`) — ils sont sauvegardés dans `~/.config/ai-cli/config` (en revanche, `USE_LXC` se configure directement en haut de `/usr/local/bin/ai`).

_(Optionnel)_ Pour utiliser la commande `ia`, ajoute un alias dans ton `~/.bashrc` ou `~/.zshrc` :

```bash
alias ia="ai"
```

---

## Utilisation d'AI-CLI

### 1. Mode interactif

Lance simplement la commande sans argument :

```bash
ai
```

#### Commandes internes disponibles

| Commande          | Alias         | Description                                                        |
| :---------------- | :------------ | :----------------------------------------------------------------- |
| `/menu`           | `/m`          | Ouvre le menu principal numéroté                                   |
| `/model`          | —             | Liste les modèles Ollama et change le modèle actif                 |
| `/ip`             | —             | Modifie l'IP ou l'URL du serveur Ollama (port `11434` par défaut)  |
| `/file [chemin]`  | —             | Charge un fichier local (script, config, log) pour analyse         |
| `/cmd [commande]` | —             | Exécute une commande shell et propose d'envoyer la sortie à l'IA   |
| `/ps`             | —             | Affiche les modèles actuellement chargés en RAM et leur expiration |
| `/pull`           | —             | Télécharge un nouveau modèle directement sur le serveur Ollama     |
| `/lxc`            | —             | Ouvre le sous-menu d'administration du conteneur LXC (nécessite `USE_LXC=1`) |
| `/clear`          | `/c`          | Efface l'historique de la conversation et rafraîchit l'écran       |
| `/help`           | `/h`, `/man`  | Affiche le manuel d'utilisation complet                            |
| `/quit`           | `/exit`, `/q` | Quitte proprement l'application                                    |

#### Sous-menu `/lxc`

> Masqué par défaut (`USE_LXC=0`), ce sous-menu est disponible lorsque `USE_LXC=1` est défini en haut de `/usr/local/bin/ai`.

|     Choix     | Action                                                                                          |
| :-----------: | :---------------------------------------------------------------------------------------------- |
| `[1]` à `[3]` | Démarrer / arrêter le conteneur, consulter son état et sa RAM                                   |
|     `[4]`     | Mettre à jour la stack (`docker compose pull && up -d` dans `/opt/ai-stack`)                    |
|     `[5]`     | Recompiler un profil `sysadmin` depuis `/opt/ai-stack/Modelfile.sysadmin` _(si tu en crées un)_ |
|     `[6]`     | Ouvrir un shell root dans le conteneur (`lxc-attach`)                                           |
|     `[7]`     | Changer le nom du conteneur LXC ciblé                                                           |

### 2. Mode One-Shot & Pipes

Utilisable directement depuis le terminal sans ouvrir l'interface interactive :

```bash
# Question directe
ai "Donne la commande tcpdump pour capturer le trafic DNS sur eth0"

# Analyse de logs via pipe
journalctl -n 30 | ai "Identifie les erreurs critiques dans ces logs"

# Redirection d'une erreur (stderr + stdout)
nginx -t 2>&1 | ai "Explique cette erreur et propose le correctif"

# Audit d'un fichier local
ai "Vérifie les bugs et failles de ce script" < ~/mon_script.sh

# Surcharge ponctuelle du modèle ou du serveur
AI_MODEL="qwen2.5-coder:0.5b" ai "Explique la différence entre SNAT et MASQUERADE"
OLLAMA_URL="http://192.168.1.50:11434" ai "Test de connexion"
```

### Configuration & Logs d'AI-CLI

L'application fonctionne entièrement en espace utilisateur (`$HOME`) et ne demande `sudo` que lors d'une action explicite dans `/lxc`.

- **Configuration persistante :** `~/.config/ai-cli/config`
- **Journal d'activité :** `~/.local/share/ai-cli/ai-cli.log`

Les variables d'environnement `OLLAMA_URL` et `AI_MODEL` ont la priorité sur la configuration pour une exécution ponctuelle.

---

## Administration du serveur

```bash
cd /opt/ai-stack

docker compose ps                               # État des conteneurs
docker compose logs -f ollama                   # Logs en direct
docker compose restart                          # Redémarrer la stack
docker compose down                             # Arrêter (modèles et données conservés)
docker compose up -d                            # Démarrer / appliquer docker-compose.yml

docker exec -it ollama ollama list              # Modèles installés
docker exec -it ollama ollama ps                # Modèles chargés en RAM
docker exec -it ollama ollama run qwen2.5:0.5b  # Chat dans le terminal du serveur
docker exec -it ollama ollama rm smollm2:135m   # Supprimer un modèle
```

Astuce : `alias ollama='docker exec -it ollama ollama'` dans `/root/.bashrc`.

### Tester l'API depuis le réseau

```bash
curl http://10.0.3.50:11434/api/version

curl -s http://10.0.3.50:11434/api/generate -d '{
  "model": "qwen2.5:0.5b",
  "prompt": "Donne la commande pour lister les ports ouverts",
  "stream": false
}' | jq -r .response
```

L'API est aussi **compatible OpenAI** : base URL `http://10.0.3.50:11434/v1`, clé API factice `ollama`.

### Mise à jour

```bash
cd /opt/ai-stack
docker compose pull && docker compose up -d && docker image prune -f
```

Ou depuis AI-CLI : `/lxc` puis `[4]`.

### Sauvegarde

```bash
cd /opt/ai-stack && docker compose stop
tar czf /root/ai-stack-$(date +%F).tar.gz -C /opt ai-stack
docker compose start
```

### Désinstallation

**Serveur IA :**

```bash
cd /opt/ai-stack && docker compose down
# Optionnel — supprime les modèles, données Open WebUI et le guide :
rm -rf /opt/ai-stack /root/OLLAMA-GUIDE.txt
```

**Client AI-CLI :**

```bash
cd client
chmod +x uninstall-client-cli.sh
sudo ./uninstall-client-cli.sh
```

Ce script supprime `/usr/local/bin/ai`, ainsi que la configuration et les logs (`~/.config/ai-cli/config`, `~/.local/share/ai-cli/ai-cli.log`, et pour l'ensemble des utilisateurs dans `/home/*/`).

---

## Dépannage

| Problème                               | Solution                                                                                                                 |
| :------------------------------------- | :----------------------------------------------------------------------------------------------------------------------- |
| Docker ne démarre pas dans le LXC      | Activer le **nesting** sur l'hôte (voir [Prérequis](#spécificité-lxc--activer-le-nesting)), puis redémarrer le conteneur |
| `connection refused` sur le port 11434 | `cd /opt/ai-stack && docker compose ps` puis `docker compose logs ollama`                                                |
| AI-CLI affiche « HORS LIGNE »          | Vérifier `OLLAMA_URL` (`/ip`) et tester `curl http://<IP>:11434/api/version` depuis le client                            |
| Réponses très lentes                   | Modèle trop gros pour la RAM / le CPU : `free -h`, `htop`, utiliser `smollm2:135m` ou `qwen2.5:0.5b`                     |
| `model not found`                      | Vérifier le tag exact avec `docker exec -it ollama ollama list`                                                          |
| Conteneur qui redémarre en boucle      | RAM insuffisante : `dmesg \| grep -i oom`, passer à un modèle plus léger                                                 |
| Open WebUI ne voit aucun modèle        | _Admin → Paramètres → Connexions_ : vérifier l'URL `http://ollama:11434`                                                 |
| Mot de passe admin Open WebUI perdu    | Stack arrêtée, sauvegarder puis supprimer `/opt/ai-stack/openwebui_data/webui.db` (efface comptes **et** conversations)  |
| Disque plein                           | `du -sh /opt/ai-stack/*`, supprimer des modèles inutilisés, `docker system prune -a`                                     |

---

## Sécurité

- L'API Ollama **n'a pas d'authentification** : ne l'expose **jamais** directement sur Internet.
- Les ports publiés par Docker **contournent `ufw`** : pour restreindre l'accès, modifie le binding dans `/opt/ai-stack/docker-compose.yml` (`127.0.0.1:11434:11434`) ou utilise la chaîne `DOCKER-USER` :
  ```bash
  iptables -I DOCKER-USER -p tcp --dport 11434 ! -s 10.0.3.0/24 -j DROP
  ```
- Pour un accès à distance, passe par un **tunnel SSH** ou un **VPN** (WireGuard) :
  ```bash
  ssh -L 11434:127.0.0.1:11434 root@10.0.3.50
  ```
- Garde `WEBUI_AUTH=true` dans `/opt/ai-stack/docker-compose.yml` et crée le compte admin dès la fin de l'installation.
- Le guide `/root/OLLAMA-GUIDE.txt` est généré avec les permissions `chmod 600`.

---

## Compatibilité

L'utilisation de cet outil est optimisée pour :

- **Serveur** : Linux avec gestionnaire de paquets APT (Debian / Ubuntu et dérivées), en bare-metal, VM ou conteneur LXC (nesting activé).
- **Client AI-CLI** : toute distribution Linux avec Bash 4+, `curl` et `jq` (Arch, Debian, Ubuntu, Fedora...).
- **Droits** : accès `root` ou `sudo` obligatoire pour l'installation du serveur ainsi que pour l'installation et la désinstallation du client AI-CLI (le client `ai` fonctionne ensuite en utilisateur standard, sauf pour les actions `/lxc`).

---

## Contribution & Licence

Ce projet est **open-source**. Vous pouvez le modifier et proposer des améliorations via des **Pull Requests**.

N'hésitez pas à ouvrir une **issue** pour toute amélioration ou correction.

**Licence** : Ce projet est sous licence libre (MIT). Libre à toi de l'adapter à ton infrastructure.

---

### Contact

- Email : **contact@nlempereur.ovh**
- Site web : https://nlempereur.ovh/contact.php
- Portfolio : https://nlempereur.ovh

---

Merci d'utiliser **AI-Lab** !
