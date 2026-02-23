# portcullis - deterministic PORT from your working directory
# https://github.com/douglance/portcullis
# Fish shell version
#
# Install: cp portcullis.fish ~/.config/fish/conf.d/portcullis.fish

# Global disable: set -gx PORTCULLIS_DISABLED 1 or set -gx PORTCULLIS 0
if test "$PORTCULLIS_DISABLED" = 1; or test "$PORTCULLIS" = 0
    set -e PORT
    exit 0 2>/dev/null; or true
end

# Resolve hash command once at load time
if command -q shasum
    set -g _PORTCULLIS_HASH_CMD shasum
else if command -q sha1sum
    set -g _PORTCULLIS_HASH_CMD sha1sum
else
    echo "portcullis: shasum or sha1sum required" >&2
    exit 1 2>/dev/null; or true
end

# Port range (configurable via PORTCULLIS_MIN / PORTCULLIS_MAX)
if not set -q PORTCULLIS_MIN
    set -gx PORTCULLIS_MIN 3000
end
if not set -q PORTCULLIS_MAX
    set -gx PORTCULLIS_MAX 9999
end

function _portcullis_compute_port
    set -l input $argv[1]
    set -l hash (echo -n "$input" | $_PORTCULLIS_HASH_CMD | string sub -l 4)
    set -l range (math "$PORTCULLIS_MAX - $PORTCULLIS_MIN + 1")
    math "0x$hash % $range + $PORTCULLIS_MIN"
end

function _portcullis_port_in_use
    lsof -iTCP:"$argv[1]" -sTCP:LISTEN -t >/dev/null 2>&1
end

function _portcullis_find_open_port
    set -l port $argv[1]
    set -l attempts 0
    while _portcullis_port_in_use "$port"; and test $attempts -lt 20
        set port (math "$port + 1")
        if test $port -gt $PORTCULLIS_MAX
            set port $PORTCULLIS_MIN
        end
        set attempts (math "$attempts + 1")
    end
    echo $port
end

# Set PORT and all framework-specific env var aliases
function _portcullis_export_port
    set -l p $argv[1]
    set -gx PORT $p

    # Python
    set -gx FLASK_RUN_PORT $p
    set -gx UVICORN_PORT $p
    set -gx STREAMLIT_SERVER_PORT $p

    # Java / JVM
    set -gx SERVER_PORT $p
    set -gx QUARKUS_HTTP_PORT $p
    set -gx MICRONAUT_SERVER_PORT $p

    # Rust
    set -gx ROCKET_PORT $p

    # .NET
    set -gx ASPNETCORE_HTTP_PORTS $p
    set -gx ASPNETCORE_URLS "http://localhost:$p"

    # Bun native server
    set -gx BUN_PORT $p
end

function _portcullis_unset_all
    set -e PORT
    set -e FLASK_RUN_PORT
    set -e UVICORN_PORT
    set -e STREAMLIT_SERVER_PORT
    set -e SERVER_PORT
    set -e QUARKUS_HTTP_PORT
    set -e MICRONAUT_SERVER_PORT
    set -e ROCKET_PORT
    set -e ASPNETCORE_HTTP_PORTS
    set -e ASPNETCORE_URLS
    set -e BUN_PORT
end

function _portcullis_set_port
    # Per-directory disable check
    if test -f .port
        set -l val (string trim < .port)
        if test "$val" = off
            _portcullis_unset_all
            set -g _PORTCULLIS_SOURCE disabled
            return
        else if string match -qr '^[0-9]+$' -- "$val"
            if test "$val" -ge 1024; and test "$val" -le 65535
                _portcullis_export_port $val
                set -g _PORTCULLIS_SOURCE pinned
                return
            end
        end
        if test -n "$val"
            echo "portcullis: invalid .port value '$val' (use a number 1024-65535 or 'off')" >&2
        end
    end

    _portcullis_export_port (_portcullis_compute_port "$PWD")
    set -g _PORTCULLIS_SOURCE hash
end

# --- JS framework detection (for npm/pnpm/yarn/bun wrapper) ---

function _portcullis_detect_framework
    set -l script_name $argv[1]
    if not test -f package.json
        return
    end

    set -l line (grep -E "\"$script_name\"" package.json 2>/dev/null | head -1)
    if test -z "$line"
        return
    end

    if string match -q '*vite*' -- "$line"
        echo vite
    else if string match -q '*astro*' -- "$line"
        echo astro
    else if string match -q '*ng *' -- "$line"
        echo ng
    else if string match -q '*react-router*' -- "$line"
        echo react-router
    end
end

function _portcullis_port_flags
    switch $argv[1]
        case vite
            echo "--port $PORT --strictPort"
        case astro
            echo "--port $PORT"
        case ng
            echo "--port $PORT"
        case react-router
            echo "--port $PORT"
    end
end

# Helper: detect framework and inject port flags for JS runner commands
function _portcullis_js_runner_exec
    set -l runner $argv[1]
    set -l subcmd $argv[2]
    set -l rest $argv[3..]

    if test -n "$PORT"; and string match -qr '^(run|dev|start)$' -- "$subcmd"
        set -l script_name
        if test "$subcmd" = run
            set script_name $rest[1]
        else
            set script_name $subcmd
        end

        if test -n "$script_name"
            set -l fw (_portcullis_detect_framework "$script_name")
            if test -n "$fw"
                set -l flags (_portcullis_port_flags "$fw")
                if test -n "$flags"
                    set -l split_flags (string split ' ' -- $flags)
                    command $runner $subcmd $rest $split_flags
                    return $status
                end
            end
        end
    end

    command $runner $subcmd $rest
end

# Wrap npm/pnpm/yarn/bun to inject --port for JS frameworks that ignore PORT
if command -q npm
    function npm --wraps=npm
        _portcullis_js_runner_exec npm $argv
    end
end

if command -q pnpm
    function pnpm --wraps=pnpm
        _portcullis_js_runner_exec pnpm $argv
    end
end

if command -q yarn
    function yarn --wraps=yarn
        _portcullis_js_runner_exec yarn $argv
    end
end

if command -q bun
    function bun --wraps=bun
        _portcullis_js_runner_exec bun $argv
    end
end

# --- Non-JS command wrappers (for tools that only accept CLI flags) ---

# Django: python manage.py runserver [addr:port]
function _portcullis_python_wrapper
    set -l real_cmd $argv[1]
    set -l rest $argv[2..]

    if test -n "$PORT"; and string match -q '*manage.py' -- "$rest[1]"; and test "$rest[2]" = runserver
        # Check if user already specified an address/port arg
        set -l has_addr 0
        for arg in $rest[3..]
            if string match -qr '^[0-9]' -- "$arg"; or string match -q '*:*' -- "$arg"
                set has_addr 1
            end
        end
        if test $has_addr -eq 0
            command $real_cmd $rest "0.0.0.0:$PORT"
            return $status
        end
    end

    command $real_cmd $rest
end

if command -q python
    function python --wraps=python
        _portcullis_python_wrapper python $argv
    end
end

if command -q python3
    function python3 --wraps=python3
        _portcullis_python_wrapper python3 $argv
    end
end

# Deno: deno serve --port
if command -q deno
    function deno --wraps=deno
        if test -n "$PORT"; and test "$argv[1]" = serve
            # Check if --port is already specified
            set -l has_port 0
            for arg in $argv
                if string match -q -- '--port' "$arg"; or string match -q -- '--port=*' "$arg"
                    set has_port 1
                end
            end
            if test $has_port -eq 0
                command deno serve --port "$PORT" $argv[2..]
                return $status
            end
        end
        command deno $argv
    end
end

# dotnet: dotnet run --urls http://localhost:PORT
if command -q dotnet
    function dotnet --wraps=dotnet
        if test -n "$PORT"; and test "$argv[1]" = run
            # Check if --urls is already specified
            set -l has_urls 0
            for arg in $argv
                if string match -q -- '--urls' "$arg"; or string match -q -- '--urls=*' "$arg"
                    set has_urls 1
                end
            end
            if test $has_urls -eq 0
                command dotnet $argv --urls "http://localhost:$PORT"
                return $status
            end
        end
        command dotnet $argv
    end
end

# --- CLI ---

function portcullis
    set -l cmd status
    if test (count $argv) -gt 0
        set cmd $argv[1]
    end

    switch $cmd
        case pin
            set -l port $argv[2]
            if test -z "$port"
                echo "Usage: portcullis pin <port>" >&2
                return 1
            end
            if not string match -qr '^[0-9]+$' -- "$port"; or test "$port" -lt 1024; or test "$port" -gt 65535
                echo "Port must be a number between 1024 and 65535" >&2
                return 1
            end
            echo "$port" > .port
            _portcullis_set_port
            echo "Pinned PORT=$PORT in $PWD"

        case unpin
            if test -f .port
                set -l val (string trim < .port)
                if test "$val" = off
                    echo "This directory is disabled, not pinned. Use 'portcullis on' instead." >&2
                    return 1
                end
                rm .port
                _portcullis_set_port
                echo "Unpinned. PORT=$PORT (from hash)"
            else
                echo "No .port file in this directory"
            end

        case off
            echo "off" > .port
            _portcullis_set_port
            echo "PORT disabled in $PWD"

        case on
            if test -f .port
                set -l val (string trim < .port)
                if test "$val" = off
                    rm .port
                    _portcullis_set_port
                    echo "PORT re-enabled. PORT=$PORT (from hash)"
                else
                    echo "Directory has a pinned port ($val), not disabled. Use 'portcullis unpin' to remove." >&2
                end
            else
                echo "PORT is already enabled here"
            end

        case port
            # Compute port for any directory (defaults to CWD)
            set -l dir $PWD
            if test (count $argv) -ge 2
                set dir $argv[2]
            end
            if not string match -q '/*' -- "$dir"
                set dir "$PWD/$dir"
            end
            # Check for .port file in target directory
            if test -f "$dir/.port"
                set -l val (string trim < "$dir/.port")
                if test "$val" = off
                    return 1
                else if string match -qr '^[0-9]+$' -- "$val"
                    if test "$val" -ge 1024; and test "$val" -le 65535
                        echo $val
                        return
                    end
                end
            end
            _portcullis_compute_port "$dir"

        case status
            echo "directory : $PWD"
            if test "$_PORTCULLIS_SOURCE" = disabled
                echo "port      : (disabled via .port)"
            else
                echo "port      : $PORT"
                echo "source    : $_PORTCULLIS_SOURCE"
                if _portcullis_port_in_use "$PORT"
                    set -l next (_portcullis_find_open_port "$PORT")
                    echo "in use    : YES (next available: $next)"
                else
                    echo "in use    : no"
                end
            end

        case doctor
            # 1. Hash command
            if command -q shasum
                echo (set_color green)"[PASS]"(set_color normal)" shasum found ("(command -v shasum)")"
            else if command -q sha1sum
                echo (set_color green)"[PASS]"(set_color normal)" sha1sum found ("(command -v sha1sum)")"
            else
                echo (set_color red)"[FAIL]"(set_color normal)" shasum/sha1sum not found"
            end

            # 2. lsof
            if command -q lsof
                echo (set_color green)"[PASS]"(set_color normal)" lsof found ("(command -v lsof)")"
            else
                echo (set_color yellow)"[WARN]"(set_color normal)" lsof not found — port-in-use detection unavailable"
            end

            # 3. Plugin loaded
            if functions -q _portcullis_compute_port
                echo (set_color green)"[PASS]"(set_color normal)" Shell plugin loaded"
            else
                echo (set_color red)"[FAIL]"(set_color normal)" Shell plugin not loaded"
            end

            # 4. PORT set
            if set -q PORT; and test -n "$PORT"
                echo (set_color green)"[PASS]"(set_color normal)" PORT=$PORT"
            else
                echo (set_color yellow)"[WARN]"(set_color normal)" PORT is not set"
            end

            # 5. Test vector
            set -l test_port (_portcullis_compute_port "/tmp")
            if test "$test_port" = 3897
                echo (set_color green)"[PASS]"(set_color normal)" Test vector: port(\"/tmp\") = 3897"
            else
                echo (set_color red)"[FAIL]"(set_color normal)" Test vector: port(\"/tmp\") = $test_port (expected 3897)"
            end

            # 6. .port in global gitignore
            set -l excludes_file (git config --global core.excludesfile 2>/dev/null)
            if test -n "$excludes_file"; and grep -q '\.port' "$excludes_file" 2>/dev/null
                echo (set_color green)"[PASS]"(set_color normal)" .port in global gitignore ($excludes_file)"
            else
                echo (set_color yellow)"[WARN]"(set_color normal)" .port not in global gitignore — run install.sh to set up"
            end

            # 7. Fish plugin file
            if test -f ~/.config/fish/conf.d/portcullis.fish
                echo (set_color green)"[PASS]"(set_color normal)" Fish plugin found in ~/.config/fish/conf.d/"
            else
                echo (set_color red)"[FAIL]"(set_color normal)" Fish plugin not found in ~/.config/fish/conf.d/"
            end

            # 8. .env/.envrc PORT conflict
            set -l conflict 0
            if test -f .env; and grep -q '^PORT=' .env 2>/dev/null
                set conflict 1
            end
            if test -f .envrc; and grep -q '^PORT=' .envrc 2>/dev/null
                set conflict 1
            end
            if test $conflict -eq 1
                echo (set_color yellow)"[WARN]"(set_color normal)" .env/.envrc contains PORT= (may conflict)"
            else
                echo (set_color green)"[PASS]"(set_color normal)" No PORT conflict in .env/.envrc"
            end

            # 9. Install directory
            set -l install_dir (dirname (dirname (status filename)))
            echo (set_color blue)"[INFO]"(set_color normal)" Install directory: $install_dir"

            # 10. Version
            set -l version (git -C "$install_dir" describe --tags 2>/dev/null; or git -C "$install_dir" rev-parse --short HEAD 2>/dev/null; or echo "unknown")
            echo (set_color blue)"[INFO]"(set_color normal)" Version: $version"

        case update
            set -l install_dir (dirname (dirname (status filename)))
            $install_dir/update.sh
            echo "Restart your shell to apply the update."

        case help
            echo 'portcullis - deterministic PORT from your working directory

Commands:
  portcullis              Show current port status
  portcullis port [dir]   Compute port for any directory (for scripts)
  portcullis pin N        Pin port N in this directory (.port file)
  portcullis unpin        Remove pinned port
  portcullis off          Disable PORT in this directory
  portcullis on           Re-enable PORT in this directory
  portcullis status       Show port, source, and whether it\'s in use
  portcullis doctor       Run diagnostic checks
  portcullis update       Update portcullis to latest version
  portcullis help         Show this help

Config:
  PORTCULLIS_DISABLED=1   Disable globally
  PORTCULLIS=0            Disable globally (alt)
  PORTCULLIS_MIN=3000     Lower bound of port range (default: 3000)
  PORTCULLIS_MAX=9999     Upper bound of port range (default: 9999)
  .port file              Per-directory: a port number, or "off"

Supported frameworks (all automatic, no config needed):
  Reads PORT natively:  Next.js, Nuxt, Remix, Express, Fastify,
                        SvelteKit, Rails, Puma, Phoenix, Gin,
                        Gunicorn, Bun
  Via env var aliases:  Flask, Uvicorn, Streamlit, Spring Boot,
                        Quarkus, Micronaut, Rocket, Laravel,
                        ASP.NET Core
  Via flag injection:   Vite, Astro, Angular, React Router,
                        Django, Deno, .NET CLI'

        case '*'
            echo "Unknown command: $cmd (try 'portcullis help')" >&2
            return 1
    end
end

# Register cd hook and set initial port
function _portcullis_on_cd --on-variable PWD
    _portcullis_set_port
end

_portcullis_set_port
