PKG_CODE="SSTless"
VERSION="692"
URL="https://www.greenwoodsoftware.com/less/less-692.tar.gz"
SHA256="61300f603798ecf1d7786570789f0ff3f5a1acf075a6fb9f756837d166e37d14"

build_less() {
    banner "Building: less ${VERSION}"
    ensure_deps less || return 1
    local dest="${STAGING}/less"
    rm -rf "$dest" "${WORK}/less-${VERSION}"

    download "${URL}" "${SOURCES}/less-${VERSION}.tar.gz" || return 1
    verify_sha256 "${SOURCES}/less-${VERSION}.tar.gz" "${SHA256}"
    cd "$WORK" && tar xf "${SOURCES}/less-${VERSION}.tar.gz" || return 1

    # less needs special handling: its Makefile links lesskey without LIBS,
    # so we do a manual configure + make instead of std_cross_build
    cd "${WORK}/less-${VERSION}" || return 1

    # less's Makefile links the helper binaries lesskey/lessecho using
    # $(LDFLAGS) only — they never consume $(LIBS).  If lesskey/lessecho
    # fail to link, COMMON_LIBS may need to move back into LDFLAGS or the
    # Makefile needs patching to add $(LIBS) to their link rules.
    # Set the offset width before the forced Solaris signal.h include.
    log "  Configuring less..."
    source_sst_cache
    ./configure \
        --host="${TARGET}" \
        --build="${BUILD}" \
        --prefix="${PREFIX}" \
        CC="${CC}" \
        CPPFLAGS="${COMMON_CPPFLAGS} -D_FILE_OFFSET_BITS=64 -I${SYSROOT}${PREFIX}/include/ncursesw" \
        CFLAGS="${COMMON_CFLAGS} -include signal.h" \
        LDFLAGS="${COMMON_LDFLAGS}" \
        LIBS="${COMMON_LIBS} -lncursesw" \
        > "${LOGS}/less-configure.log" 2>&1 \
    || { log "  Configure FAILED. Last 50 lines:"; tail -50 "${LOGS}/less-configure.log"; return 1; }

    log "  Building less..."
    logged_make "${LOGS}/less-make.log" -j"${NPROC}" || return 1

    log "  Installing less to staging..."
    logged_make "${LOGS}/less-install.log" install prefix="${dest}${PREFIX}" || return 1

    pkg_staging "${PKG_CODE}" "${VERSION}" "${dest}" "${PACKAGES_DIR}/less"
}
