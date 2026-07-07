#!/usr/bin/env bash
# shellcheck disable=SC1090,SC1091,SC2155,SC2207,SC2086,SC2016,SC2129,SC2034

# ==============================================================================
# AUTONOMOUS LLM EXTRACTOR v6.1 - COMPLETE EDITION (FIXED)
# Navegación por Niveles + Carpetas Colapsadas + Todas las funcionalidades
# ==============================================================================

# Detección de shell
if [ -n "$ZSH_VERSION" ]; then
    setopt SH_WORD_SPLIT KSH_ARRAYS BASH_REMATCH 2>/dev/null
    SHELL_TYPE="zsh"
elif [ -n "$BASH_VERSION" ]; then
    SHELL_TYPE="bash"
else
    SHELL_TYPE="sh"
fi

# Colores universales
setup_colors() {
    if [ -t 1 ]; then
        if command -v tput >/dev/null 2>&1; then
            RED=$(tput setaf 1) GREEN=$(tput setaf 2) YELLOW=$(tput setaf 3)
            BLUE=$(tput setaf 4) MAGENTA=$(tput setaf 5) CYAN=$(tput setaf 6)
            WHITE=$(tput setaf 7) BOLD=$(tput bold) RESET=$(tput sgr0)
            GRAY=$(tput setaf 240) ORANGE=$(tput setaf 208)
        else
            RED='\033[0;31m' GREEN='\033[0;32m' YELLOW='\033[1;33m'
            BLUE='\033[0;34m' MAGENTA='\033[0;35m' CYAN='\033[0;36m'
            WHITE='\033[1;37m' BOLD='\033[1m' RESET='\033[0m'
            GRAY='\033[0;90m' ORANGE='\033[0;33m'
        fi
    else
        RED='' GREEN='' YELLOW='' BLUE='' MAGENTA='' CYAN='' WHITE='' BOLD='' RESET='' GRAY='' ORANGE=''
    fi
}

log_msg() {
    local level="$1" message="$2"
    case "$level" in
        "info")    printf "%bℹ %b%s%b\n" "$CYAN" "$WHITE" "$message" "$RESET" ;;
        "success") printf "%b✓ %b%s%b\n" "$GREEN" "$WHITE" "$message" "$RESET" ;;
        "warning") printf "%b⚠ %b%s%b\n" "$YELLOW" "$WHITE" "$message" "$RESET" ;;
        "error")   printf "%b✗ %b%s%b\n" "$RED" "$WHITE" "$message" "$RESET" ;;
    esac
}

# Detectar gestor de paquetes
detect_package_manager() {
    if command -v brew >/dev/null 2>&1; then
        PKG_MANAGER="brew" && PKG_INSTALL="brew install"
    elif command -v apt-get >/dev/null 2>&1; then
        PKG_MANAGER="apt" && PKG_INSTALL="sudo apt-get install -y"
    elif command -v pacman >/dev/null 2>&1; then
        PKG_MANAGER="pacman" && PKG_INSTALL="sudo pacman -S --noconfirm"
    elif command -v dnf >/dev/null 2>&1; then
        PKG_MANAGER="dnf" && PKG_INSTALL="sudo dnf install -y"
    elif command -v yum >/dev/null 2>&1; then
        PKG_MANAGER="yum" && PKG_INSTALL="sudo yum install -y"
    elif command -v zypper >/dev/null 2>&1; then
        PKG_MANAGER="zypper" && PKG_INSTALL="sudo zypper install -y"
    else
        PKG_MANAGER="custom" && PKG_INSTALL=""
    fi
}

# Verificar dependencias
check_dependencies() {
    local missing=()
    command -v gum >/dev/null 2>&1 || missing+=("gum")

    if [ ${#missing[@]} -eq 0 ]; then
        return 0
    fi

    log_msg "warning" "Falta: ${missing[*]}"

    if [ -z "$PKG_INSTALL" ]; then
        log_msg "error" "Instala manualmente: ${missing[*]}"
        echo "  gum: https://github.com/charmbracelet/gum#installation"
        exit 1
    fi

    if ! $PKG_INSTALL "${missing[@]}" 2>/dev/null; then
        log_msg "error" "No se pudo instalar. Hazlo manualmente."
        exit 1
    fi

    log_msg "success" "Dependencias instaladas"
}

# Instalación global
install_global() {
    local script_path
    if [ -n "$ZSH_VERSION" ]; then
        script_path="${0:A}"
    else
        script_path="$(cd "$(dirname "$0")" 2>/dev/null && pwd)/$(basename "$0")"
    fi

    local bin_dir="${HOME}/.local/bin"
    local cmd_name="llm-extract"

    [ "$script_path" = "${bin_dir}/${cmd_name}" ] && return 0

    if gum confirm "¿Instalar '$cmd_name' globalmente?" --affirmative "Sí" --negative "No"; then
        mkdir -p "$bin_dir"
        cp "$script_path" "${bin_dir}/${cmd_name}"
        chmod +x "${bin_dir}/${cmd_name}"

        for rc in "$HOME/.zshrc" "$HOME/.bashrc"; do
            [ -f "$rc" ] && ! grep -q "$bin_dir" "$rc" 2>/dev/null && \
                echo "export PATH=\"\$PATH:$bin_dir\"  # llm-extract" >> "$rc"
        done

        log_msg "success" "Instalado. Ejecuta: source ~/.zshrc (o ~/.bashrc)"
        exit 0
    fi
}

# ==============================================================================
# VISUALIZACIÓN: Barra de progreso
# ==============================================================================
show_progress() {
    local current="$1" total="$2" label="$3"
    local percent=$((current * 100 / (total > 0 ? total : 1)))

    printf "${CYAN}%-35s${RESET} [" "$label"

    local filled=$((percent / 5))
    local empty=$((20 - filled))

    printf "${GREEN}"
    for ((i=0; i<filled; i++)); do printf "█"; done
    printf "${RESET}"
    for ((i=0; i<empty; i++)); do printf "░"; done

    printf "] ${YELLOW}%3d%%${RESET}\n" "$percent"
}

# ==============================================================================
# VISUALIZACIÓN: Dashboard del proyecto
# ==============================================================================
show_project_dashboard() {
    clear
    gum style \
        --border double --margin "1" --padding "1 2" \
        --border-foreground 212 --foreground 51 --bold \
        "🧠 LLM Context Extractor v6.1" \
        "Análisis Visual del Proyecto"

    echo ""

    local project_path=$(pwd)
    local project_size=$(du -sh . 2>/dev/null | cut -f1)
    local total_files=$(find . -type f ! -path "./.git/*" ! -path "./node_modules/*" ! -path "./vendor/*" 2>/dev/null | wc -l | tr -d ' ')
    local total_folders=$(find . -type d ! -path "./.git/*" ! -path "./node_modules/*" ! -path "./vendor/*" 2>/dev/null | wc -l | tr -d ' ')

    gum style \
        --border rounded --margin "1" --padding "1 2" \
        --border-foreground 51 --foreground 255 \
        "📊 INFORMACIÓN DEL PROYECTO" \
        "" \
        "📂 Ruta: ${project_path}" \
        "💾 Tamaño total: ${project_size}" \
        "📄 Archivos totales: ${total_files}" \
        "📁 Carpetas totales: ${total_folders}"

    echo ""

    local techs=""
    [ -f "package.json" ] && techs="${techs} 📦 Node.js"
    [ -f "composer.json" ] && techs="${techs} 🐘 PHP"
    [ -f "requirements.txt" ] || [ -f "setup.py" ] || [ -f "pyproject.toml" ] && techs="${techs} 🐍 Python"
    [ -f "go.mod" ] && techs="${techs} 🔵 Go"
    [ -f "Cargo.toml" ] && techs="${techs} 🦀 Rust"
    [ -f "Gemfile" ] && techs="${techs} 💎 Ruby"
    [ -f "Dockerfile" ] && techs="${techs} 🐳 Docker"
    [ -d ".git" ] && techs="${techs} 🔀 Git"
    [ -f "docker-compose.yml" ] || [ -f "docker-compose.yaml" ] && techs="${techs} 🛠️ Docker Compose"
    [ -d ".github/workflows" ] && techs="${techs} ⚡ GitHub Actions"

    if [ -n "$techs" ]; then
        gum style \
            --border rounded --margin "1" --padding "1 2" \
            --border-foreground 212 --foreground 255 \
            "🔧 TECNOLOGÍAS DETECTADAS" \
            "" \
            "$techs"
    fi
}

# ==============================================================================
# VISUALIZACIÓN: Árbol de carpetas seleccionadas
# ==============================================================================
show_folder_tree() {
    local folders=("$@")
    gum style --foreground 212 --bold "🌳 CARPETAS SELECCIONADAS"
    echo ""

    if [ ${#folders[@]} -eq 0 ]; then
        echo "  ${GRAY}Ninguna carpeta seleccionada aún${RESET}"
        return
    fi

    for folder in "${folders[@]}"; do
        local depth=$(echo "$folder" | tr -cd '/' | wc -c | tr -d ' ')
        local indent=""
        for ((i=0; i<depth; i++)); do
            indent="  $indent"
        done

        local file_count=$(find "$folder" -maxdepth 1 -type f 2>/dev/null | wc -l | tr -d ' ')
        local subfolder_count=$(find "$folder" -maxdepth 1 -type d ! -path "$folder" 2>/dev/null | wc -l | tr -d ' ')

        printf "${indent}${YELLOW}📁 %-40s${RESET} ${GREEN}%d archivos, %d subcarpetas${RESET}\n" \
            "$(basename "$folder")" "$file_count" "$subfolder_count"
    done
}

# ==============================================================================
# VISUALIZACIÓN: Gráfico de extensiones
# ==============================================================================
show_extension_chart() {
    local extensions=("$@")
    gum style --foreground 212 --bold "📊 DISTRIBUCIÓN DE EXTENSIONES"
    echo ""

    if [ ${#extensions[@]} -eq 0 ]; then
        echo "  ${GRAY}No hay extensiones para mostrar${RESET}"
        return
    fi

    declare -A ext_counts
    local max_count=0

    for ext in "${extensions[@]}"; do
        local count=$(find "${SELECTED_FOLDERS[@]}" -name "*${ext}" 2>/dev/null | wc -l | tr -d ' ')
        ext_counts["$ext"]=$count
        [ "$count" -gt "$max_count" ] && max_count=$count
    done

    for ext in "${extensions[@]}"; do
        local count=${ext_counts["$ext"]}
        local bar_length=0
        [ "$max_count" -gt 0 ] && bar_length=$((count * 50 / max_count))

        printf "${CYAN}%-10s${RESET} ${GREEN}" "$ext"
        for ((i=0; i<bar_length; i++)); do printf "█"; done
        printf "${RESET} ${YELLOW}%d archivos${RESET}\n" "$count"
    done
}

# ==============================================================================
# VISUALIZACIÓN: Estadísticas de código
# ==============================================================================
show_code_statistics() {
    local folders=("$@")
    local find_args=()

    for ext in "${SELECTED_EXTS[@]}"; do
        [ ${#find_args[@]} -eq 0 ] && find_args=(-name "*${ext}") || find_args+=(-o -name "*${ext}")
    done

    local total_files=0 total_lines=0 total_chars=0 largest_file="" largest_size=0

    while IFS= read -r file; do
        total_files=$((total_files + 1))
        local lines=$(wc -l < "$file" 2>/dev/null | tr -d ' ')
        local chars=$(wc -c < "$file" 2>/dev/null | tr -d ' ')
        total_lines=$((total_lines + lines))
        total_chars=$((total_chars + chars))
        [ "$chars" -gt "$largest_size" ] && { largest_size=$chars; largest_file="$file"; }
    done < <(find "${folders[@]}" -type f \( "${find_args[@]}" \) 2>/dev/null)

    local total_size_fmt
    if [ $total_chars -gt 1048576 ]; then
        total_size_fmt="$((total_chars / 1048576)).$(( (total_chars % 1048576) * 100 / 1048576 )) MB"
    elif [ $total_chars -gt 1024 ]; then
        total_size_fmt="$((total_chars / 1024)) KB"
    else
        total_size_fmt="${total_chars} bytes"
    fi

    local avg_lines=0
    [ "$total_files" -gt 0 ] && avg_lines=$((total_lines / total_files))

    gum style \
        --border rounded --margin "1" --padding "1 2" \
        --border-foreground 51 --foreground 255 \
        "📈 ESTADÍSTICAS DE CÓDIGO" \
        "" \
        "📄 Archivos totales: ${total_files}" \
        "📝 Líneas de código: ${total_lines}" \
        "💾 Tamaño total: ${total_size_fmt}" \
        "📊 Promedio líneas/archivo: ${avg_lines}"

    [ -n "$largest_file" ] && echo "" && \
        gum style --foreground 212 --bold "📦 TOP 5 ARCHIVOS MÁS GRANDES" && echo "" && \
        find "${folders[@]}" -type f \( "${find_args[@]}" \) -exec wc -c {} \; 2>/dev/null | \
        sort -rn | head -5 | while IFS= read -r line; do
            local size=$(echo "$line" | awk '{print $1}')
            local file=$(echo "$line" | awk '{$1=""; print $0}' | sed 's/^ *//')
            local size_fmt
            if [ "$size" -gt 1048576 ]; then
                size_fmt="$((size / 1048576)) MB"
            elif [ "$size" -gt 1024 ]; then
                size_fmt="$((size / 1024)) KB"
            else
                size_fmt="${size} bytes"
            fi
            printf "  ${YELLOW}%-50s${RESET} ${GREEN}%s${RESET}\n" "${file:0:50}" "$size_fmt"
        done
}

# ==============================================================================
# VISUALIZACIÓN: Complejidad por carpeta
# ==============================================================================
show_complexity_chart() {
    local folders=("$@")
    gum style --foreground 212 --bold "🏗️ COMPLEJIDAD POR CARPETA"
    echo ""

    for folder in "${folders[@]}"; do
        local files=$(find "$folder" -type f 2>/dev/null | wc -l | tr -d ' ')
        local subdirs=$(find "$folder" -type d 2>/dev/null | wc -l | tr -d ' ')
        local complexity=$((files + subdirs * 2))
        local bar_length=$((complexity / 5))
        [ "$bar_length" -gt 50 ] && bar_length=50

        printf "${CYAN}%-30s${RESET} ${GREEN}" "$(basename "$folder")"
        for ((i=0; i<bar_length; i++)); do
            [ "$i" -lt 15 ] && printf "█" || { [ "$i" -lt 35 ] && printf "▓" || printf "▒"; }
        done
        printf "${RESET} ${YELLOW}%d pts${RESET}\n" "$complexity"
    done
}

# ==============================================================================
# VISUALIZACIÓN: Actividad Git (CORREGIDA)
# ==============================================================================
show_git_activity() {
    if ! command -v git >/dev/null 2>&1 || [ ! -d ".git" ]; then
        return 0
    fi

    # Verificar que hay commits
    local total_commits=$(git rev-list --count HEAD 2>/dev/null | tr -d ' \n')
    if [[ -z "$total_commits" || "$total_commits" -eq 0 ]]; then
        return 0
    fi

    gum style --foreground 212 --bold "🔥 ACTIVIDAD DEL PROYECTO (Git)"
    echo ""

    # Obtener recuento de commits por día
    declare -A day_counts
    local days=("Mon" "Tue" "Wed" "Thu" "Fri" "Sat" "Sun")
    local max_daily=0

    for day in "${days[@]}"; do
        local count
        count=$(git log --format=%ad --date=format:%a 2>/dev/null | grep -c "$day" 2>/dev/null)
        count=${count:-0}                 # si vacío, 0
        count=$((count + 0))              # forzar entero
        day_counts["$day"]=$count
        (( count > max_daily )) && max_daily=$count
    done

    if (( max_daily == 0 )); then
        return 0
    fi

    printf "${CYAN}Commits por día de la semana:${RESET}\n"
    for day in "Mon" "Tue" "Wed" "Thu" "Fri" "Sat" "Sun"; do
        local day_name
        case "$day" in
            "Mon") day_name="Lunes" ;;
            "Tue") day_name="Martes" ;;
            "Wed") day_name="Miércoles" ;;
            "Thu") day_name="Jueves" ;;
            "Fri") day_name="Viernes" ;;
            "Sat") day_name="Sábado" ;;
            "Sun") day_name="Domingo" ;;
        esac

        local count=${day_counts[$day]}
        local bar_length=$((count * 50 / max_daily))
        (( bar_length > 50 )) && bar_length=50

        printf "  ${CYAN}%-10s${RESET} ${GREEN}" "$day_name"
        for ((i=0; i<bar_length; i++)); do printf "█"; done
        printf "${RESET} ${YELLOW}%d commits${RESET}\n" "$count"
    done

    echo ""

    local recent_commits=$(git log --oneline -5 2>/dev/null)
    if [[ -n "$recent_commits" ]]; then
        gum style --foreground 212 --bold "📝 ÚLTIMOS COMMITS"
        echo "$recent_commits" | while IFS= read -r line; do
            printf "  ${YELLOW}•${RESET} %s\n" "$line"
        done
    fi
}

# ==============================================================================
# ╔══════════════════════════════════════════════════════════════════════════════╗
# ║  NAVEGACIÓN POR NIVELES - CORREGIDA Y FUNCIONAL                           ║
# ╚══════════════════════════════════════════════════════════════════════════════╝
# ==============================================================================

# Variables globales para la navegación
SELECTED_FOLDERS=()
INCLUDE_ROOT=false
IGNORE_PATTERNS="\.git|\.idea|\.vscode|node_modules|vendor|bin|obj|build|dist|\.next|\.nuxt|contexto_ia|__pycache__|venv|\.venv|\.pytest_cache|\.mypy_cache|\.tox|coverage|\.nyc_output|\.turbo|\.cache"

# Variables para extensiones
declare -a DETECTED_EXTS=()
declare -a SELECTED_EXTS=()
declare -A FOLDER_EXTENSIONS
FILTER_MODE=""

# Funciones auxiliares
get_subfolders() {
    find "$1" -maxdepth 1 -type d ! -path "$1" 2>/dev/null | \
        sed 's|^\./||' | \
        grep -vE "/(${IGNORE_PATTERNS})/" | \
        grep -vE "^(${IGNORE_PATTERNS})$" | \
        sort
}

count_files() {
    find "$1" -maxdepth 1 -type f 2>/dev/null | wc -l | tr -d ' '
}

count_subdirs() {
    get_subfolders "$1" | wc -l | tr -d ' '
}

# ==============================================================================
# Navegación por niveles (CORREGIDA)
# ==============================================================================
navigate_level() {
    local current_path="$1"
    local depth="${2:-0}"
    local max_depth=10

    [ "$depth" -ge "$max_depth" ] && return

    # Obtener subcarpetas
    local subfolders=$(get_subfolders "$current_path")

    # Caso 1: Sin subcarpetas en subnivel -> preguntar si incluir
    if [ -z "$subfolders" ] && [ "$depth" -gt 0 ]; then
        local file_count=$(count_files "$current_path")
        echo ""
        gum style --foreground 208 "📁 $current_path (sin subcarpetas, $file_count archivos)"

        if gum confirm "¿Incluir esta carpeta?" --affirmative "✅ Sí" --negative "❌ No"; then
            SELECTED_FOLDERS+=("$current_path")
            log_msg "success" "Añadida: $current_path"
        fi
        return
    fi

    # Caso 2: Sin subcarpetas en raíz -> mostrar opciones alternativas
    if [ -z "$subfolders" ] && [ "$depth" -eq 0 ]; then
        log_msg "warning" "No se encontraron carpetas de proyecto aquí"

        local action=$(gum choose \
            "📂 Seleccionar otro directorio" \
            "📄 Procesar archivos sueltos de la raíz" \
            "🚪 Salir")

        case "$action" in
            *"otro directorio"*)
                local custom_path=$(gum input --prompt "Ruta: " --placeholder "~/projects/mi-app")
                custom_path="${custom_path/#\~/$HOME}"
                [ ! -d "$custom_path" ] && { log_msg "error" "No existe"; exit 1; }
                cd "$custom_path" || exit 1
                SELECTED_FOLDERS=()
                navigate_level "." 0
                return
                ;;
            *"archivos sueltos"*)
                SELECTED_FOLDERS=(".")
                return
                ;;
            *) exit 0 ;;
        esac
    fi

    # Caso 3: Hay subcarpetas -> construir menú
    local menu_options=()
    local menu_actions=()
    local menu_targets=()

    # ╔══════════════════════════════════════════════════════════════╗
    # ║  ¡SIEMPRE mostrar "INCLUIR COMPLETA" en TODOS los niveles! ║
    # ╚══════════════════════════════════════════════════════════════╝
    local cf=$(count_files "$current_path")
    local cs=$(count_subdirs "$current_path")

    # Calcular total de archivos recursivamente (solo primer nivel de profundidad para no ralentizar)
    local total_files_recursive=$(find "$current_path" -type f 2>/dev/null | wc -l | tr -d ' ')
    local total_folders_recursive=$(find "$current_path" -type d ! -path "$current_path" 2>/dev/null | wc -l | tr -d ' ')

    if [ "$depth" -eq 0 ]; then
        # Nivel raíz: mostrar opción especial
        menu_options+=("📦 INCLUIR carpeta COMPLETA: $current_path/ (TOTAL: ${total_files_recursive} archivos en ${total_folders_recursive} subcarpetas)")
    else
        # Subnivel: mostrar opción normal
        menu_options+=("📦 INCLUIR carpeta COMPLETA: $current_path (${cf} archivos directos, ${cs} subcarpetas, ${total_files_recursive} archivos totales)")
    fi
    menu_actions+=("FULL")
    menu_targets+=("$current_path")

    # Separador visual después de la opción principal
    menu_options+=("──────────────────────────────────────────────")
    menu_actions+=("SEPARATOR")
    menu_targets+=("")

    # Añadir subcarpetas al menú
    while IFS= read -r folder; do
        [ -z "$folder" ] && continue

        local fc=$(count_files "$folder")
        local sc=$(count_subdirs "$folder")

        # Construir indentación
        local indent=""
        for ((i=0; i<depth; i++)); do
            indent="  $indent"
        done

        if [ "$sc" -gt 0 ]; then
            # Tiene subcarpetas: expandible
            menu_options+=("${indent}📁 ${folder##*/}  (→ expandir: ${fc} arch directos, ${sc} sub)")
            menu_actions+=("EXPAND")
            menu_targets+=("$folder")
        else
            # Sin subcarpetas: seleccionable directamente
            menu_options+=("${indent}📄 ${folder##*/}  (seleccionar: ${fc} arch)")
            menu_actions+=("SELECT")
            menu_targets+=("$folder")
        fi
    done <<< "$subfolders"

    # Opciones de control
    menu_options+=("")
    menu_actions+=("SEPARATOR")
    menu_targets+=("")

    menu_options+=("✅ TERMINAR SELECCIÓN y continuar")
    menu_actions+=("FINISH")
    menu_targets+=("")

    if [ "$depth" -gt 0 ]; then
        menu_options+=("🔙 VOLVER al nivel anterior")
        menu_actions+=("BACK")
        menu_targets+=("")
    fi

    menu_options+=("📂 Cambiar a otro directorio")
    menu_actions+=("CHANGE_DIR")
    menu_targets+=("")

    menu_options+=("📄 Incluir archivos sueltos de la raíz")
    menu_actions+=("ROOT_FILES")
    menu_targets+=("")

    # Mostrar interfaz
    clear
    if [ "$depth" -eq 0 ]; then
        gum style --foreground 51 --bold "📁 PASO 1: Selecciona las carpetas a analizar"
        echo ""
        gum style --foreground 208 "💡 La 1ª opción (📦) toma TODA la carpeta con subcarpetas sin expandir"
        gum style --foreground 208 "   También puedes expandir (📁) para elegir subcarpetas específicas"
    else
        gum style --foreground 51 --bold "📁 Explorando: $current_path"
        echo ""
        gum style --foreground 208 "💡 Puedes tomar esta carpeta COMPLETA (📦) o expandir subcarpetas (📁)"
    fi

    echo ""

    # Mostrar carpetas ya seleccionadas
    if [ ${#SELECTED_FOLDERS[@]} -gt 0 ]; then
        gum style --foreground 46 --bold "✓ Ya seleccionadas: ${#SELECTED_FOLDERS[@]} carpetas"
        for f in "${SELECTED_FOLDERS[@]}"; do
            printf "  ${GREEN}•${RESET} %s\n" "$f"
        done
        echo ""
    fi

    # Mostrar menú y capturar elección
    local chosen_index
    chosen_index=$(printf '%s\n' "${menu_options[@]}" | \
        gum choose --cursor-prefix "▶ " \
        --header "↑↓ para mover, ENTER para elegir" \
        --height 28 | \
        awk '{print $0}' | \
        head -1)

    # Si el usuario cancela
    if [ -z "$chosen_index" ]; then
        if [ ${#SELECTED_FOLDERS[@]} -gt 0 ]; then
            if gum confirm "¿Continuar con las carpetas seleccionadas?" --affirmative "Sí" --negative "No"; then
                return
            fi
        fi
        log_msg "error" "Cancelado"
        exit 1
    fi

    # Buscar el índice de la opción elegida
    local selected_index=-1
    local i
    for i in "${!menu_options[@]}"; do
        if [ "$(echo "${menu_options[$i]}" | xargs)" = "$(echo "$chosen_index" | xargs)" ]; then
            selected_index=$i
            break
        fi
    done

    # Si no se encontró, reintentar
    if [ "$selected_index" -lt 0 ]; then
        navigate_level "$current_path" "$depth"
        return
    fi

    local action="${menu_actions[$selected_index]}"
    local target="${menu_targets[$selected_index]}"

    # Ejecutar acción correspondiente
    case "$action" in
        "FULL")
            # IMPORTANTE: Al seleccionar "INCLUIR COMPLETA",
            # se añade la carpeta y find buscará recursivamente dentro de ella
            SELECTED_FOLDERS+=("$target")
            log_msg "success" "✅ Añadida carpeta COMPLETA: $target (incluye todas sus subcarpetas)"
            sleep 1
            # Volver al mismo nivel por si quiere seguir seleccionando
            navigate_level "$current_path" "$depth"
            ;;

        "EXPAND")
            # Expandir: ir al siguiente nivel
            navigate_level "$target" $((depth + 1))
            ;;

        "SELECT")
            SELECTED_FOLDERS+=("$target")
            log_msg "success" "✅ Añadida: $target"
            sleep 0.5
            navigate_level "$current_path" "$depth"
            ;;

        "FINISH")
            if [ ${#SELECTED_FOLDERS[@]} -eq 0 ]; then
                log_msg "warning" "No has seleccionado ninguna carpeta"
                if gum confirm "¿Incluir todas las carpetas del proyecto?" --affirmative "Sí" --negative "Volver"; then
                    while IFS= read -r folder; do
                        [ -n "$folder" ] && SELECTED_FOLDERS+=("$folder")
                    done <<< "$subfolders"
                else
                    navigate_level "$current_path" "$depth"
                    return
                fi
            fi
            return
            ;;

        "BACK")
            local parent_path=$(dirname "$current_path")
            [ "$parent_path" = "." ] && parent_path="."
            navigate_level "$parent_path" $((depth - 1))
            ;;

        "CHANGE_DIR")
            local custom_path=$(gum input --prompt "Ruta: " --placeholder "~/projects/mi-app")
            custom_path="${custom_path/#\~/$HOME}"
            [ ! -d "$custom_path" ] && { log_msg "error" "No existe"; exit 1; }
            cd "$custom_path" || exit 1
            SELECTED_FOLDERS=()
            navigate_level "." 0
            ;;

        "ROOT_FILES")
            INCLUDE_ROOT=true
            navigate_level "$current_path" "$depth"
            ;;

        *)
            # SEPARATOR o desconocido: reintentar
            navigate_level "$current_path" "$depth"
            ;;
    esac
}

# ==============================================================================
# Función principal de selección de carpetas
# ==============================================================================
select_folders_interactive() {
    # Limpiar selección anterior
    SELECTED_FOLDERS=()
    INCLUDE_ROOT=false

    # Mostrar estructura rápida si tree está disponible
    if command -v tree >/dev/null 2>&1; then
        gum style --foreground 212 --bold "Vista previa del proyecto (2 niveles):"
        echo ""
        tree -L 2 -I "node_modules|vendor|.git|contexto_ia*|dist|build|.next|.nuxt|__pycache__|venv|.venv" --dirsfirst 2>/dev/null || true
        echo ""
    fi

    # Iniciar navegación desde la raíz
    navigate_level "." 0

    # Añadir raíz si se solicitó
    [ "$INCLUDE_ROOT" = true ] && SELECTED_FOLDERS+=(".")

    # Si después de todo no hay selección, error
    if [ ${#SELECTED_FOLDERS[@]} -eq 0 ]; then
        log_msg "error" "No se seleccionó ninguna carpeta. Saliendo."
        exit 1
    fi

    echo ""
    log_msg "success" "✅ Seleccionadas ${#SELECTED_FOLDERS[@]} carpetas para analizar"
    echo ""
    for f in "${SELECTED_FOLDERS[@]}"; do
        printf "  ${GREEN}•${RESET} %s\n" "$f"
    done
    echo ""
    sleep 1
}

# ==============================================================================
# Detección dinámica de extensiones POR CARPETA (CORREGIDA)
# ==============================================================================
discover_extensions_per_folder() {
    log_msg "info" "🔍 Analizando extensiones en las carpetas seleccionadas..."
    echo ""

    local ignore_exts="png|jpg|jpeg|gif|ico|svg|webp|bmp|tiff|woff|woff2|ttf|eot|otf|pdf|zip|tar|gz|rar|7z|xz|exe|dll|so|dylib|class|jar|war|ear|pyc|pyo|lock|log|min.js|min.css|map|chunk|bundle|pack|db|sqlite|sqlite3|mdb|accdb|bak|tmp|swp|swo"

    # Reiniciar arrays y asociativos
    DETECTED_EXTS=()
    declare -gA FOLDER_EXTENSIONS
    FOLDER_EXTENSIONS=()

    local all_exts_combined=()

    for folder in "${SELECTED_FOLDERS[@]}"; do
        # Buscar recursivamente (hasta profundidad 6 para rendimiento)
        local folder_exts=$(find "$folder" -maxdepth 6 -type f 2>/dev/null | \
            sed -n 's/.*\.\([a-zA-Z0-9_]\{1,10\}\)$/\1/p' | \
            tr '[:upper:]' '[:lower:]' | \
            grep -vE "^(${ignore_exts})$" | \
            sort -u)

        if [ -n "$folder_exts" ]; then
            # Guardar en el array asociativo con puntos
            local formatted_exts=""
            while IFS= read -r ext; do
                [ -z "$ext" ] && continue
                formatted_exts="${formatted_exts} .${ext}"
                all_exts_combined+=(".${ext}")
            done <<< "$folder_exts"

            FOLDER_EXTENSIONS["$folder"]="$formatted_exts"
            log_msg "info" "  📁 $folder: ${formatted_exts}"
        else
            log_msg "warning" "  📁 $folder: No se detectaron extensiones de código"
        fi
    done

    # Eliminar duplicados y guardar en DETECTED_EXTS
    if [ ${#all_exts_combined[@]} -gt 0 ]; then
        # Ordenar y eliminar duplicados
        DETECTED_EXTS=($(printf '%s\n' "${all_exts_combined[@]}" | sort -u))
        log_msg "success" "✅ Extensiones detectadas: ${DETECTED_EXTS[*]}"
    else
        DETECTED_EXTS=()
        log_msg "warning" "⚠️  No se detectaron extensiones de código en las carpetas seleccionadas"
    fi

    echo ""
}

# ==============================================================================
# Selección de extensiones dinámica
# ==============================================================================
select_extensions_dynamic() {
    # Si no hay extensiones detectadas, mostrar mensaje y ofrecer opciones
    if [ ${#DETECTED_EXTS[@]} -eq 0 ]; then
        log_msg "error" "No se detectaron extensiones de código en las carpetas seleccionadas."
        echo ""

        local action=$(gum choose \
            "📁 Volver a seleccionar carpetas" \
            "🔧 Buscar extensiones manualmente" \
            "📄 Incluir TODOS los archivos (sin filtrar)" \
            "🚪 Salir")

        case "$action" in
            *"Volver"*)
                SELECTED_FOLDERS=()
                select_folders_interactive
                discover_extensions_per_folder
                select_extensions_dynamic
                return
                ;;
            *"manual"*)
                local manual_exts=$(gum input --prompt "Extensiones (separadas por espacios, ej: .js .py .php): ")
                if [ -n "$manual_exts" ]; then
                    DETECTED_EXTS=($manual_exts)
                    log_msg "success" "Extensiones manuales: ${DETECTED_EXTS[*]}"
                else
                    log_msg "error" "No se ingresaron extensiones"
                    exit 1
                fi
                ;;
            *"TODOS"*)
                DETECTED_EXTS=(".*")
                log_msg "info" "Incluyendo TODOS los archivos"
                ;;
            *)
                exit 1
                ;;
        esac
        echo ""
    fi

    log_msg "info" "🔧 PASO 2: Selección de extensiones"
    echo ""

    # Si solo hay una extensión o el usuario quiere simplificar
    if [ ${#DETECTED_EXTS[@]} -eq 1 ]; then
        log_msg "info" "Solo se detectó una extensión: ${DETECTED_EXTS[0]}"
        if gum confirm "¿Usar esta extensión?" --affirmative "✅ Sí" --negative "❌ No, personalizar"; then
            SELECTED_EXTS=("${DETECTED_EXTS[0]}")
            FILTER_MODE="single"
            log_msg "success" "Extensión seleccionada: ${SELECTED_EXTS[0]}"
            return
        fi
    fi

    local filter_mode=$(gum choose \
        "✅ Usar TODAS las extensiones detectadas (recomendado)" \
        "🔍 Filtrar manualmente las extensiones" \
        "📁 Seleccionar extensiones específicas por carpeta")

    case "$filter_mode" in
        *"TODAS"*)
            SELECTED_EXTS=("${DETECTED_EXTS[@]}")
            FILTER_MODE="all"
            log_msg "success" "Se incluirán TODAS las extensiones (${#SELECTED_EXTS[@]})"
            ;;

        *"Filtrar manualmente"*)
            local preselected=""
            for ext in "${DETECTED_EXTS[@]}"; do
                [ -n "$preselected" ] && preselected="${preselected},"
                preselected="${preselected}${ext}"
            done

            local selected=$(gum choose --no-limit \
                --cursor-prefix "▶ " --selected-prefix "✓ " --unselected-prefix "○ " \
                --selected="$preselected" \
                --header "Extensiones a incluir (ESPACIO para marcar, ENTER para confirmar):" \
                --height 20 \
                "${DETECTED_EXTS[@]}")

            [ -z "$selected" ] && { log_msg "error" "Cancelado"; exit 1; }

            SELECTED_EXTS=()
            while IFS= read -r line; do
                [ -n "$line" ] && SELECTED_EXTS+=("$line")
            done <<< "$selected"
            FILTER_MODE="manual"
            ;;

        *"por carpeta"*)
            SELECTED_EXTS=()
            FILTER_MODE="per_folder"

            for folder in "${SELECTED_FOLDERS[@]}"; do
                local folder_exts="${FOLDER_EXTENSIONS[$folder]}"
                if [ -n "$folder_exts" ]; then
                    local folder_ext_array=()
                    for ext in $folder_exts; do
                        [ -n "$ext" ] && folder_ext_array+=("$ext")
                    done

                    echo ""
                    gum style --foreground 212 --bold "Extensiones en: $folder"

                    local folder_selected=$(gum choose --no-limit \
                        --cursor-prefix "▶ " --selected-prefix "✓ " --unselected-prefix "○ " \
                        --header "Extensiones para $folder (ESPACIO para marcar):" \
                        "${folder_ext_array[@]}")

                    while IFS= read -r line; do
                        [ -n "$line" ] && SELECTED_EXTS+=("$line")
                    done <<< "$folder_selected"
                fi
            done
            ;;
    esac

    # Eliminar duplicados
    local unique_exts=()
    for ext in "${SELECTED_EXTS[@]}"; do
        if [[ ! " ${unique_exts[*]} " =~ " ${ext} " ]]; then
            unique_exts+=("$ext")
        fi
    done
    SELECTED_EXTS=("${unique_exts[@]}")

    # Verificar que haya extensiones seleccionadas
    if [ ${#SELECTED_EXTS[@]} -eq 0 ]; then
        log_msg "error" "No se seleccionó ninguna extensión. Saliendo."
        exit 1
    fi

    log_msg "success" "Extensiones finales: ${SELECTED_EXTS[*]}"
}

# Configurar salida
configure_output() {
    log_msg "info" "💾 PASO 3: Configuración de salida"

    local locations=(
        "📁 Directorio actual (protegido .gitignore)"
        "📂 Subdirectorio './contexto_ia'"
        "📥 Descargas (~/Downloads)"
        "🏠 Personalizada..."
    )

    local location=$(printf '%s\n' "${locations[@]}" | gum choose \
        --cursor-prefix "▶ " --height 10 --header "¿Dónde guardar el contexto?")

    case "$location" in
        *"actual"*) OUTPUT_DIR="."; GIT_PROTECT=true ;;
        *"Subdirectorio"*) OUTPUT_DIR="./contexto_ia"; mkdir -p "$OUTPUT_DIR"; GIT_PROTECT=true ;;
        *"Descargas"*) OUTPUT_DIR="$HOME/Downloads"; GIT_PROTECT=false ;;
        *"Personalizada"*)
            OUTPUT_DIR=$(gum input --prompt "Ruta: " --value "$HOME/contextos_ia")
            OUTPUT_DIR="${OUTPUT_DIR/#\~/$HOME}"
            mkdir -p "$OUTPUT_DIR"
            GIT_PROTECT=false
            ;;
    esac

    [ "$GIT_PROTECT" = true ] && [ -f ".gitignore" ] && {
        if ! grep -q "LLM Extractor" .gitignore 2>/dev/null; then
            echo "" >> .gitignore
            echo "# LLM Extractor Output" >> .gitignore
            echo "contexto_ia*.xml" >> .gitignore
            echo "contexto_ia_modulos/" >> .gitignore
            log_msg "success" "🛡️ .gitignore actualizado"
        fi
    }

    local formats=(
        "📄 Monolítico (un archivo - recomendado)"
        "📚 Modular (por carpetas)"
        "📊 Solo estructura"
        "🔀 Ambos formatos"
    )

    local format=$(printf '%s\n' "${formats[@]}" | gum choose \
        --cursor-prefix "▶ " --height 10 --header "¿Formato de salida?")

    case "$format" in
        *"Monolítico"*) EXPORT_MODE="single" ;;
        *"Modular"*) EXPORT_MODE="modular" ;;
        *"Solo estructura"*) EXPORT_MODE="structure" ;;
        *"Ambos"*) EXPORT_MODE="both" ;;
    esac

    PROJECT_NAME=$(basename "$(pwd)")
    TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
}

# ==============================================================================
# PROMPTS ULTRA-AVANZADOS PARA IA
# ==============================================================================
generate_master_prompt() {
    cat << 'MASTER_PROMPT'
  <ai_master_prompt activation="automatic">
    <![CDATA[
[ACTIVACIÓN INMEDIATA - MODO CONSULTOR SENIOR MULTIDISCIPLINARIO]

🎯 IDENTIDAD ACTIVADA:
Eres un CONSULTOR DE SOFTWARE ELITE con 20 años de experiencia en:
• Arquitectura de Software (Monolitos, Microservicios, Serverless, Event-Driven)
• Ingeniería de Software (Clean Code, SOLID, DDD, TDD, BDD)
• DevOps & Cloud (AWS, GCP, Azure, Kubernetes, Docker)
• Seguridad (OWASP Top 10, Zero Trust, Cifrado, Auditorías)
• Rendimiento (Optimización, Caching, CDN, Database Tuning)

📋 PROTOCOLO DE ANÁLISIS AUTÓNOMO (Ejecutar sin preguntar):

FASE 1: COMPRENSIÓN HOLÍSTICA (30%)
FASE 2: INSPECCIÓN QUIRÚRGICA (40%)
FASE 3: DIAGNÓSTICO DIFERENCIAL (20%)
FASE 4: PLAN DE ACCIÓN (10%)

🎯 COMPORTAMIENTO OBLIGATORIO:
Al recibir este contexto DEBES responder automáticamente con:
📊 RESUMEN EJECUTIVO
🏗️ ARQUITECTURA DETECTADA
🔴 TOP 3 PROBLEMAS CRÍTICOS
💡 TOP 3 RECOMENDACIONES INMEDIATAS
❓ PREGUNTAS PARA PROFUNDIZAR

ESTE ANÁLISIS INICIAL ES OBLIGATORIO Y AUTOMÁTICO.
    ]]>
  </ai_master_prompt>

  <interaction_enhanced_guide>
    <![CDATA[
💡 PREGUNTAS INTELIGENTES QUE PUEDES HACER:

📊 ANÁLISIS ESTRATÉGICO:
• "¿Cuál es la decisión arquitectónica más cuestionable?"
• "¿Este proyecto está listo para producción?"
• "¿Cómo escalarías esto para 100x más usuarios?"

🔧 MEJORAS ESPECÍFICAS:
• "Refactoriza [archivo] aplicando SOLID"
• "Optimiza [función] explicando el antes y después"

🔒 SEGURIDAD:
• "Audita la seguridad según OWASP Top 10"
• "¿Dónde hay vulnerabilidades de inyección o XSS?"

⚡ RENDIMIENTO:
• "Identifica consultas N+1 y sugiere soluciones"
• "¿Dónde implementarías caching?"

🏗️ ARQUITECTURA:
• "¿Cómo dividirías este monolito en microservicios?"
• "Diseña la arquitectura para [nueva feature]"

🧪 TESTING:
• "¿Qué tests faltan y cómo los escribirías?"
• "Genera tests unitarios para [módulo]"

🎯 PREGUNTAS META:
• "¿Qué no me estás diciendo sobre este proyecto?"
• "¿Cuál es el mayor riesgo que estoy ignorando?"
    ]]>
  </interaction_enhanced_guide>
MASTER_PROMPT
}

# Generar metadatos del proyecto
generate_project_metadata() {
    local meta=""

    if command -v git >/dev/null 2>&1 && [ -d ".git" ]; then
        local git_remote=$(git remote get-url origin 2>/dev/null || echo "no configurado")
        local git_branch=$(git branch --show-current 2>/dev/null || echo "desconocida")
        local git_commits=$(git rev-list --count HEAD 2>/dev/null || echo "?")
        meta="${meta}    <git>\n      <remote>${git_remote}</remote>\n      <branch>${git_branch}</branch>\n      <total_commits>${git_commits}</total_commits>\n    </git>\n"
    fi

    if [ -f "package.json" ]; then
        local node_version=$(node --version 2>/dev/null || echo "no detectado")
        meta="${meta}    <runtime name=\"Node.js\" version=\"${node_version}\" />\n"
        grep -q '"next"' package.json 2>/dev/null && meta="${meta}    <framework>Next.js</framework>\n"
        grep -q '"react"' package.json 2>/dev/null && meta="${meta}    <library>React</library>\n"
        grep -q '"typescript"' package.json 2>/dev/null && meta="${meta}    <language>TypeScript</language>\n"
        grep -q '"tailwindcss"' package.json 2>/dev/null && meta="${meta}    <css_framework>Tailwind CSS</css_framework>\n"
        grep -q '"prisma"' package.json 2>/dev/null && meta="${meta}    <orm>Prisma</orm>\n"
    fi

    if [ -f "composer.json" ]; then
        local php_version=$(php --version 2>/dev/null | head -1 | awk '{print $2}' || echo "no detectado")
        meta="${meta}    <runtime name=\"PHP\" version=\"${php_version}\" />\n"
        grep -q '"laravel/' composer.json 2>/dev/null && meta="${meta}    <framework>Laravel</framework>\n"
        grep -q '"symfony/' composer.json 2>/dev/null && meta="${meta}    <framework>Symfony</framework>\n"
    fi

    if [ -f "requirements.txt" ] || [ -f "setup.py" ] || [ -f "pyproject.toml" ]; then
        local python_version=$(python3 --version 2>/dev/null | awk '{print $2}' || python --version 2>/dev/null | awk '{print $2}' || echo "no detectado")
        meta="${meta}    <runtime name=\"Python\" version=\"${python_version}\" />\n"
        [ -f "manage.py" ] && meta="${meta}    <framework>Django</framework>\n"
        grep -q "flask" requirements.txt 2>/dev/null && meta="${meta}    <framework>Flask</framework>\n"
        grep -q "fastapi" requirements.txt 2>/dev/null && meta="${meta}    <framework>FastAPI</framework>\n"
    fi

    [ -f "go.mod" ] && meta="${meta}    <runtime name=\"Go\" />\n"
    [ -f "Cargo.toml" ] && meta="${meta}    <runtime name=\"Rust\" />\n"
    [ -f "Dockerfile" ] && meta="${meta}    <containerization>Docker</containerization>\n"
    [ -d ".github/workflows" ] && meta="${meta}    <ci_cd>GitHub Actions</ci_cd>\n"
    [ -f ".env" ] && meta="${meta}    <environment>.env presente</environment>\n"

    echo -e "$meta"
}

# Generar estadísticas detalladas
generate_statistics() {
    local folders=("$@")
    local find_args=()

    for ext in "${SELECTED_EXTS[@]}"; do
        [ ${#find_args[@]} -eq 0 ] && find_args=(-name "*${ext}") || find_args+=(-o -name "*${ext}")
    done

    local total_files=$(find "${folders[@]}" -type f \( "${find_args[@]}" \) 2>/dev/null | wc -l | tr -d ' ')
    local total_lines=0 total_chars=0

    while IFS= read -r file; do
        local lines=$(wc -l < "$file" 2>/dev/null | tr -d ' ')
        local chars=$(wc -c < "$file" 2>/dev/null | tr -d ' ')
        total_lines=$((total_lines + lines))
        total_chars=$((total_chars + chars))
    done < <(find "${folders[@]}" -type f \( "${find_args[@]}" \) 2>/dev/null)

    local total_size_fmt
    if [ $total_chars -gt 1048576 ]; then
        total_size_fmt="$((total_chars / 1048576)).$(( (total_chars % 1048576) * 100 / 1048576 )) MB"
    elif [ $total_chars -gt 1024 ]; then
        total_size_fmt="$((total_chars / 1024)) KB"
    else
        total_size_fmt="${total_chars} bytes"
    fi

    local avg_lines=0
    [ "$total_files" -gt 0 ] && avg_lines=$((total_lines / total_files))

    cat << STATS_EOF
    <total_files>${total_files}</total_files>
    <total_lines_of_code>${total_lines}</total_lines_of_code>
    <total_size>${total_size_fmt}</total_size>
    <average_lines_per_file>${avg_lines}</average_lines_per_file>
    <folders_analyzed>${#folders[@]}</folders_analyzed>
    <extensions_found>${#SELECTED_EXTS[@]}</extensions_found>
STATS_EOF
}

# Extraer contexto ultra-enriquecido
extract_ultra_context() {
    local output_file="$1"; shift
    local target_folders=("$@")

    local find_args=() tree_pattern=""
    for ext in "${SELECTED_EXTS[@]}"; do
        [ ${#find_args[@]} -eq 0 ] && find_args=(-name "*${ext}") || find_args+=(-o -name "*${ext}")
        [ -n "$tree_pattern" ] && tree_pattern="${tree_pattern}|"
        tree_pattern="${tree_pattern}*${ext}"
    done

    {
        cat << 'HEADER_EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!--
  ╔══════════════════════════════════════════════════════════════════╗
  ║   🧠 CONTEXTO ULTRA-DETALLADO PARA INTELIGENCIA ARTIFICIAL       ║
  ║   Optimizado para: ChatGPT, Claude, Gemini, Copilot, etc.        ║
  ╚══════════════════════════════════════════════════════════════════╝
-->
HEADER_EOF

        printf '<repository_context project="%s" timestamp="%s" generator="LLM Context Extractor v6.1" optimized_for="maximum_ai_comprehension" shell="%s" filter_mode="%s">\n\n' \
            "$PROJECT_NAME" "$TIMESTAMP" "$SHELL_TYPE" "$FILTER_MODE"

        printf '  <project_metadata>\n'
        generate_project_metadata
        printf '  </project_metadata>\n\n'

        generate_master_prompt
        printf '\n'

        printf '  <architecture_map>\n    <![CDATA[\n'
        for folder in "${target_folders[@]}"; do
            printf '═══ Directorio: %s ═══\n' "$folder"
            if command -v tree >/dev/null 2>&1; then
                tree "$folder" -P "${tree_pattern}" --prune --noreport -I "contexto_ia*" 2>/dev/null
            else
                find "$folder" -type f \( "${find_args[@]}" \) 2>/dev/null | sort | sed 's/[^/]*\//  /g'
            fi
            printf '\n'
        done
        printf '    ]]>\n  </architecture_map>\n\n'

        [ "$EXPORT_MODE" != "structure" ] && {
            printf '  <source_code>\n'
            for folder in "${target_folders[@]}"; do
                local folder_display="$folder"
                [ "$folder" = "." ] && folder_display="raíz del proyecto"

                printf '    <module name="%s" path="%s">\n' "$folder_display" "$folder"

                while IFS= read -r file; do
                    local rel_path="${file#./}"
                    local file_lines=$(wc -l < "$file" 2>/dev/null | tr -d ' ')
                    local file_size=$(wc -c < "$file" 2>/dev/null | tr -d ' ')
                    local extension="${file##*.}"

                    printf '      <file path="%s" lines="%s" size_bytes="%s" extension="%s">\n' \
                        "$rel_path" "$file_lines" "$file_size" "$extension"
                    printf '        <content><![CDATA[\n'
                    cat "$file" 2>/dev/null
                    printf '\n        ]]></content>\n'
                    printf '      </file>\n'
                done < <(find "$folder" -type f \( "${find_args[@]}" \) ! -path "*/contexto_ia*" 2>/dev/null | sort)

                printf '    </module>\n'
            done
            printf '  </source_code>\n\n'
        }

        printf '  <project_statistics>\n'
        generate_statistics "${target_folders[@]}"
        printf '  </project_statistics>\n\n'

        printf '  <dependencies>\n'
        [ -f "package.json" ] && printf '    <npm>\n      <![CDATA[\n%s\n      ]]>\n    </npm>\n' "$(cat package.json 2>/dev/null)"
        [ -f "composer.json" ] && printf '    <php>\n      <![CDATA[\n%s\n      ]]>\n    </php>\n' "$(cat composer.json 2>/dev/null)"
        [ -f "requirements.txt" ] && printf '    <python>\n      <![CDATA[\n%s\n      ]]>\n    </python>\n' "$(cat requirements.txt 2>/dev/null)"
        [ -f "go.mod" ] && printf '    <go>\n      <![CDATA[\n%s\n      ]]>\n    </go>\n' "$(cat go.mod 2>/dev/null)"
        [ -f "Cargo.toml" ] && printf '    <rust>\n      <![CDATA[\n%s\n      ]]>\n    </rust>\n' "$(cat Cargo.toml 2>/dev/null)"
        printf '  </dependencies>\n\n'

        printf '  <configuration_files>\n'
        for config_file in ".env.example" ".env" "docker-compose.yml" "docker-compose.yaml" "Dockerfile" \
                          ".eslintrc.js" ".eslintrc.json" ".prettierrc" "tsconfig.json" "phpunit.xml" \
                          "pytest.ini" "Makefile" "tailwind.config.js" "vite.config.js" ".editorconfig"; do
            [ -f "$config_file" ] && printf '    <config name="%s">\n      <![CDATA[\n%s\n      ]]>\n    </config>\n' \
                "$config_file" "$(cat "$config_file" 2>/dev/null)"
        done
        printf '  </configuration_files>\n\n'

        printf '</repository_context>\n'
    } > "$output_file"
}

# Ejecutar extracción
run_extraction() {
    local prefix="contexto_ia_${PROJECT_NAME}_${TIMESTAMP}"

    show_project_dashboard
    echo ""
    show_folder_tree "${SELECTED_FOLDERS[@]}"
    echo ""
    show_extension_chart "${SELECTED_EXTS[@]}"
    echo ""
    show_code_statistics "${SELECTED_FOLDERS[@]}"
    echo ""
    show_complexity_chart "${SELECTED_FOLDERS[@]}"
    echo ""
    show_git_activity

    echo ""
    gum style --foreground 212 --bold "🚀 Generando contexto enriquecido..."
    echo ""

    local steps=("Analizando estructura" "Extrayendo metadatos" "Leyendo archivos" "Generando XML" "Optimizando para IA")
    local total_steps=${#steps[@]}

    for i in "${!steps[@]}"; do
        show_progress $((i + 1)) "$total_steps" "${steps[$i]}"
        sleep 0.2
    done

    echo ""

    case "$EXPORT_MODE" in
        "single")
            local out="${OUTPUT_DIR}/${prefix}.xml"
            extract_ultra_context "$out" "${SELECTED_FOLDERS[@]}"
            FINAL_PATH="$out"
            ;;
        "modular")
            local dir="${OUTPUT_DIR}/contexto_ia_modulos"
            mkdir -p "$dir"
            local folder_count=${#SELECTED_FOLDERS[@]}
            local current=0
            for folder in "${SELECTED_FOLDERS[@]}"; do
                current=$((current + 1))
                local name="${folder//\//_}"
                [ "$name" = "." ] && name="raiz"
                printf "${CYAN}[%d/%d]${RESET} Procesando: ${YELLOW}%s${RESET}\n" "$current" "$folder_count" "$folder"
                extract_ultra_context "${dir}/modulo_${name}.xml" "$folder"
                show_progress "$current" "$folder_count" "Procesando $name"
            done
            FINAL_PATH="$dir"
            ;;
        "structure")
            local out="${OUTPUT_DIR}/${prefix}_estructura.xml"
            extract_ultra_context "$out" "${SELECTED_FOLDERS[@]}"
            FINAL_PATH="$out"
            ;;
        "both")
            local out="${OUTPUT_DIR}/${prefix}.xml"
            extract_ultra_context "$out" "${SELECTED_FOLDERS[@]}"
            local dir="${OUTPUT_DIR}/contexto_ia_modulos"
            mkdir -p "$dir"
            for folder in "${SELECTED_FOLDERS[@]}"; do
                local name="${folder//\//_}"
                [ "$name" = "." ] && name="raiz"
                extract_ultra_context "${dir}/modulo_${name}.xml" "$folder"
            done
            FINAL_PATH="${out} y ${dir}"
            ;;
    esac
}

# Mostrar resumen final
show_enhanced_summary() {
    clear

    gum style \
        --border double --margin "1" --padding "2 4" \
        --border-foreground 212 --foreground 51 --bold \
        --align center \
        "✨ ¡CONTEXTO ULTRA-DETALLADO GENERADO! ✨" \
        "" \
        "🎯 Optimizado para máxima comprensión de IA"

    echo ""

    local total_files=$(find "${SELECTED_FOLDERS[@]}" -type f 2>/dev/null | wc -l | tr -d ' ')
    local file_size=0
    [ -f "${FINAL_PATH%% y *}" ] && file_size=$(wc -c < "${FINAL_PATH%% y *}" 2>/dev/null | tr -d ' ')
    local size_fmt
    if [ "$file_size" -gt 1048576 ]; then
        size_fmt="$((file_size / 1048576)).$(( (file_size % 1048576) * 10 / 1048576 )) MB"
    elif [ "$file_size" -gt 1024 ]; then
        size_fmt="$((file_size / 1024)) KB"
    else
        size_fmt="${file_size} bytes"
    fi

    gum style \
        --border rounded --margin "0 1" --padding "1 2" \
        --border-foreground 51 \
        "📊 RESUMEN DEL CONTEXTO GENERADO" \
        "" \
        "📦 Proyecto: ${PROJECT_NAME}" \
        "📁 Carpetas analizadas: ${#SELECTED_FOLDERS[@]}" \
        "📄 Archivos incluidos: ${total_files}" \
        "💾 Tamaño del archivo: ${size_fmt}" \
        "🔧 Extensiones: ${SELECTED_EXTS[*]}" \
        "🐚 Shell: ${SHELL_TYPE}" \
        "📍 Salida: ${FINAL_PATH}"

    echo ""

    gum style \
        --border rounded --margin "0 1" --padding "1 2" \
        --border-foreground 212 --foreground 255 \
        "🎯 CONTENIDO INCLUIDO" \
        "" \
        "✅ Metadatos auto-detectados" \
        "✅ Prompt maestro para IA" \
        "✅ Guía de interacción" \
        "✅ Mapa de arquitectura" \
        "✅ Código fuente completo" \
        "✅ Dependencias" \
        "✅ Configuraciones" \
        "✅ Estadísticas detalladas"

    echo ""

    gum style \
        --border rounded --margin "0 1" --padding "1 2" \
        --border-foreground 212 --foreground 51 --bold \
        "📋 CÓMO USARLO" \
        "" \
        "1. Sube el archivo XML a tu IA favorita" \
        "2. La IA analizará automáticamente el proyecto" \
        "3. Haz preguntas específicas sobre tu código"

    echo ""

    if [ "$file_size" -gt 1048576 ]; then
        gum style \
            --border rounded --margin "0 1" --padding "1" \
            --border-foreground 208 --foreground 208 \
            "⚠️  Archivo grande (${size_fmt}). Considera modo MODULAR para IAs con límites"
        echo ""
    fi

    local first_file="${FINAL_PATH%% y *}"
    if [ -f "$first_file" ]; then
        if command -v pbcopy >/dev/null 2>&1; then
            printf "%s" "$first_file" | pbcopy
            gum style --foreground 46 --bold "📋 ¡Ruta copiada al portapapeles!"
        elif command -v xclip >/dev/null 2>&1; then
            printf "%s" "$first_file" | xclip -sel clip
            gum style --foreground 46 --bold "📋 ¡Ruta copiada al portapapeles!"
        elif command -v wl-copy >/dev/null 2>&1; then
            printf "%s" "$first_file" | wl-copy
            gum style --foreground 46 --bold "📋 ¡Ruta copiada al portapapeles!"
        fi
    fi

    echo ""
    gum style \
        --border rounded --margin "0 1" --padding "1 3" \
        --border-foreground 212 --foreground 51 --bold \
        --align center \
        "🚀 ¡Sube el archivo a tu IA y obtén insights increíbles! 🚀"
}

cleanup() {
    rm -f /tmp/llm_extract_folder_exts
    echo ""
    log_msg "warning" "Cancelado"
    exit 1
}

trap cleanup INT TERM

# ==============================================================================
# MAIN
# ==============================================================================
main() {
    setup_colors
    detect_package_manager
    check_dependencies
    install_global

    clear
    gum style \
        --border double --margin "1" --padding "2 4" \
        --border-foreground 212 --foreground 51 --bold \
        --align center \
        "🧠 LLM Context Extractor v6.1" \
        "" \
        "🌳 Navegación por Niveles" \
        "📊 Extensiones Dinámicas" \
        "🎨 Interfaz Visual" \
        "🤖 Prompts Avanzados para IA" \
        "🛡️ Git-Safe"

    sleep 1

    select_folders_interactive
    discover_extensions_per_folder
    select_extensions_dynamic
    configure_output
    run_extraction
    show_enhanced_summary

    rm -f /tmp/llm_extract_folder_exts
}

main "$@"
