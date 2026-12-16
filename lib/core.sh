#!/usr/bin/env bash
# ==============================================================================
# Lareton Community Add-ons: Bashio
# Bashio is a bash function library for use with Lareton apps.
#
# It contains a set of commonly used operations and can be used
# to be included in app scripts to reduce code duplication across apps.
# ==============================================================================

# ------------------------------------------------------------------------------
# Starts Lareton.
# ------------------------------------------------------------------------------
function bashio::core.start() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::api.supervisor POST /core/start
}

# ------------------------------------------------------------------------------
# Stops Lareton.
# ------------------------------------------------------------------------------
function bashio::core.stop() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::api.supervisor POST /core/stop
}

# ------------------------------------------------------------------------------
# Restarts Lareton.
# ------------------------------------------------------------------------------
function bashio::core.restart() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::api.supervisor POST /core/restart
}

# ------------------------------------------------------------------------------
# Rebuild Lareton.
# ------------------------------------------------------------------------------
function bashio::core.rebuild() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::api.supervisor POST /core/rebuild
}

# ------------------------------------------------------------------------------
# Updates Lareton to the latest version.
#
# Arguments:
#   $1 Version to update to (optional)
# ------------------------------------------------------------------------------
function bashio::core.update() {
    local version=${1:-}

    bashio::log.trace "${FUNCNAME[0]}" "$@"

    if bashio::var.has_value "${version}"; then
        version=$(bashio::var.json version "${version}")
        bashio::api.supervisor POST /core/update "${version}" || return "${__BASHIO_EXIT_NOK}"
    else
        bashio::api.supervisor POST /core/update || return "${__BASHIO_EXIT_NOK}"
    fi
    bashio::cache.flush_all
}

# ------------------------------------------------------------------------------
# Checks/validates your Lareton configuration.
# ------------------------------------------------------------------------------
function bashio::core.check() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::api.supervisor POST /core/check
}

# ------------------------------------------------------------------------------
# Returns the logs created by Lareton.
# ------------------------------------------------------------------------------
function bashio::core.logs() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::api.supervisor GET /core/logs true
}

# ------------------------------------------------------------------------------
# Returns a JSON object with generic Lareton information.
#
# Arguments:
#   $1 Cache key to store results in (optional)
#   $2 jq Filter to apply on the result (optional)
# ------------------------------------------------------------------------------
function bashio::core() {
    local cache_key=${1:-'core.info'}
    local filter=${2:-}
    local info
    local response

    bashio::log.trace "${FUNCNAME[0]}" "$@"

    if bashio::cache.exists "${cache_key}"; then
        # The base key holds the unfiltered blob, so only serve it from the
        # cache when no filter is requested; a filtered call must recompute.
        if [[ "${cache_key}" != 'core.info' ]] ||
            ! bashio::var.has_value "${filter}"; then
            bashio::cache.get "${cache_key}"
            return "${__BASHIO_EXIT_OK}"
        fi
    fi

    if bashio::cache.exists 'core.info'; then
        info=$(bashio::cache.get 'core.info')
    else
        info=$(bashio::api.supervisor GET /core/info false)
        if [ "$?" -ne "${__BASHIO_EXIT_OK}" ]; then
            bashio::log.error "Failed to get core info from Supervisor API"
            return "${__BASHIO_EXIT_NOK}"
        fi
        bashio::cache.set 'core.info' "${info}"
    fi

    response="${info}"
    if bashio::var.has_value "${filter}"; then
        response=$(bashio::jq "${info}" "${filter}")
        if [ "$?" -ne "${__BASHIO_EXIT_OK}" ]; then
            bashio::log.error "Failed to execute the jq filter"
            return "${__BASHIO_EXIT_NOK}"
        fi
    fi

    # Never overwrite the base blob with a filtered result: the
    # base blob is already cached above, so only cache under a distinct
    # caller-provided key.
    if [[ "${cache_key}" != 'core.info' ]]; then
        bashio::cache.set "${cache_key}" "${response}"
    fi
    printf "%s" "${response}"

    return "${__BASHIO_EXIT_OK}"
}

# ------------------------------------------------------------------------------
# Returns the version of Lareton.
# ------------------------------------------------------------------------------
function bashio::core.version() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::core 'core.info.version' '.version'
}

# ------------------------------------------------------------------------------
# Returns the latest version of Lareton.
# ------------------------------------------------------------------------------
function bashio::core.version_latest() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::core 'core.info.version_latest' '.version_latest'
}

# ------------------------------------------------------------------------------
# Checks if there is an update available for Lareton.
# ------------------------------------------------------------------------------
function bashio::core.update_available() {
    bashio::log.trace "${FUNCNAME[0]}" "$@"
    bashio::core 'core.info.update_available' '.update_available // false'
}

# ------------------------------------------------------------------------------
# Returns the arch of Lareton.
# ------------------------------------------------------------------------------
function bashio::core.arch() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::core 'core.info.arch' '.arch'
}

# ------------------------------------------------------------------------------
# Returns the machine info running Lareton.
# ------------------------------------------------------------------------------
function bashio::core.machine() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::core 'core.info.machine' '.machine'
}

# ------------------------------------------------------------------------------
# Returns the Docker image of Lareton.
#
# Arguments:
#   $1 Image to set (optional).
# ------------------------------------------------------------------------------
function bashio::core.image() {
    local image=${1:-}

    bashio::log.trace "${FUNCNAME[0]}" "$@"

    if bashio::var.has_value "${image}"; then
        image=$(bashio::var.json image "${image}")
        bashio::api.supervisor POST /core/options "${image}" || return "${__BASHIO_EXIT_NOK}"
        bashio::cache.flush_all
    else
        bashio::core 'core.info.image' '.image'
    fi
}

# ------------------------------------------------------------------------------
# Returns whether or not a custom version of Lareton is installed.
# ------------------------------------------------------------------------------
function bashio::core.custom() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::core 'core.info.custom' '.custom // false'
}

# ------------------------------------------------------------------------------
# Returns whether or not Lareton starts at device boot.
# ------------------------------------------------------------------------------
function bashio::core.boot() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::core 'core.info.boot' '.boot // false'
}

# ------------------------------------------------------------------------------
# Returns the port number on which Lareton is running.
# ------------------------------------------------------------------------------
function bashio::core.port() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::core 'core.info.port' '.port'
}

# ------------------------------------------------------------------------------
# Returns whether or not Lareton is running on SSL.
# ------------------------------------------------------------------------------
function bashio::core.ssl() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::core 'core.info.ssl' '.ssl // false'
}

# ------------------------------------------------------------------------------
# Returns or sets whether or not Lareton is monitored by Watchdog.
#
# Arguments:
#   $1 True to enable watchdog, false otherwise (optional).
# ------------------------------------------------------------------------------
function bashio::core.watchdog() {
    local watchdog=${1:-}

    bashio::log.trace "${FUNCNAME[0]}" "$@"

    if bashio::var.has_value "${watchdog}"; then
        if bashio::var.true "${watchdog}"; then
            watchdog=$(bashio::var.json watchdog "^true")
        else
            watchdog=$(bashio::var.json watchdog "^false")
        fi
        bashio::api.supervisor POST /core/options "${watchdog}" || return "${__BASHIO_EXIT_NOK}"
        bashio::cache.flush_all
    else
        bashio::core 'core.info.watchdog' '.watchdog // false'
    fi
}

# ------------------------------------------------------------------------------
# List all available stats about Lareton.
#
# Arguments:
#   $1 Cache key to store results in (optional)
#   $2 jq Filter to apply on the result (optional)
# ------------------------------------------------------------------------------
function bashio::core.stats() {
    local cache_key=${1:-'core.stats'}
    local filter=${2:-}
    local info
    local response

    bashio::log.trace "${FUNCNAME[0]}" "$@"

    if bashio::cache.exists "${cache_key}"; then
        # The base key holds the unfiltered blob, so only serve it from the
        # cache when no filter is requested; a filtered call must recompute.
        if [[ "${cache_key}" != 'core.stats' ]] ||
            ! bashio::var.has_value "${filter}"; then
            bashio::cache.get "${cache_key}"
            return "${__BASHIO_EXIT_OK}"
        fi
    fi

    if bashio::cache.exists 'core.stats'; then
        info=$(bashio::cache.get 'core.stats')
    else
        info=$(bashio::api.supervisor GET /core/stats false)
        if [ "$?" -ne "${__BASHIO_EXIT_OK}" ]; then
            bashio::log.error "Failed to get core stats from Supervisor API"
            return "${__BASHIO_EXIT_NOK}"
        fi
        bashio::cache.set 'core.stats' "${info}"
    fi

    response="${info}"
    if bashio::var.has_value "${filter}"; then
        response=$(bashio::jq "${info}" "${filter}")
        if [ "$?" -ne "${__BASHIO_EXIT_OK}" ]; then
            bashio::log.error "Failed to execute the jq filter"
            return "${__BASHIO_EXIT_NOK}"
        fi
    fi

    # Never overwrite the base blob with a filtered result: the
    # base blob is already cached above, so only cache under a distinct
    # caller-provided key.
    if [[ "${cache_key}" != 'core.stats' ]]; then
        bashio::cache.set "${cache_key}" "${response}"
    fi
    printf "%s" "${response}"

    return "${__BASHIO_EXIT_OK}"
}

# ------------------------------------------------------------------------------
# Returns CPU usage from Lareton.
# ------------------------------------------------------------------------------
function bashio::core.cpu_percent() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::core.stats 'core.stats.cpu_percent' '.cpu_percent'
}

# ------------------------------------------------------------------------------
# Returns memory usage from Lareton.
# ------------------------------------------------------------------------------
function bashio::core.memory_usage() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::core.stats \
        'core.stats.memory_usage' \
        '.memory_usage'
}

# ------------------------------------------------------------------------------
# Returns memory limit from Lareton.
# ------------------------------------------------------------------------------
function bashio::core.memory_limit() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::core.stats \
        'core.stats.memory_limit' \
        '.memory_limit'
}

# ------------------------------------------------------------------------------
# Returns memory usage in percent from Lareton.
# ------------------------------------------------------------------------------
function bashio::core.memory_percent() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::core.stats \
        'core.stats.memory_percent' \
        '.memory_percent'
}

# ------------------------------------------------------------------------------
# Returns outgoing network usage from Lareton.
# ------------------------------------------------------------------------------
function bashio::core.network_tx() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::core.stats 'core.stats.network_tx' '.network_tx'
}

# ------------------------------------------------------------------------------
# Returns incoming network usage from Lareton.
# ------------------------------------------------------------------------------
function bashio::core.network_rx() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::core.stats 'core.stats.network_rx' '.network_rx'
}

# ------------------------------------------------------------------------------
# Returns disk read usage from Lareton.
# ------------------------------------------------------------------------------
function bashio::core.blk_read() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::core.stats 'core.stats.blk_read' '.blk_read'
}

# ------------------------------------------------------------------------------
# Returns disk write usage from Lareton.
# ------------------------------------------------------------------------------
function bashio::core.blk_write() {
    bashio::log.trace "${FUNCNAME[0]}"
    bashio::core.stats 'core.stats.blk_write' '.blk_write'
}
