# What sdk/component.mk has to know about slopcrypto. sdk/ has a slopcrypto too, an older one, but
# nothing here uses it: sdk/sdk.mk sees slopcrypto/library.mk (D-263 in Slopinux/slopinux).

# The version of the next release, only here. A release is the source of the library: a program
# pins the archive by its SHA-256. libslopcrypto-ubsan.a is only for test programs, and an rlib
# works only with the rustc that made it.
RELEASE_VERSION := 0.1.0
RELEASE_LIBRARY := libslopcrypto.a libslopcrypto-ubsan.a libslopcrypto.rlib
RELEASE_SOURCES := LICENSE slopcrypto/vars.mk slopcrypto/library.mk \
                   $(shell find slopcrypto/include slopcrypto/src slopcrypto/rust \
                       -name '*.[ch]' -o -name '*.rs')
# The package is for C programs built on Slopinux (D-261). Its files are what recipe/ makes with the
# slopcc that slopcc.release pins, not GCC's library (D-280).
RELEASE_RECIPE  := lib/libslopcrypto.a include/slopcrypto.h
UBSAN_PROGRAMS  := slopcrypto-test-ubsan

# `make` builds the whole library, not only what the audited programs link.
ALL_TARGETS += $(RELEASE_LIBRARY:%=$(LIBDIR)/%)

# The vectors and the Rust declarations as programs of the system.
$(eval $(call BOOT_TEST,slopcrypto,tests/slopcrypto/boot.sl,slopcrypto-test slopcrypto-rust-test))

# The library in the package is another build than the one that slopcrypto-test-run tests. So the
# vectors run with exactly that library too, and slopcrypto-test.sh compares the conditional jumps in
# its objects with the list for slopcc. The script finds them where a build has them.
PACKAGE_TEST := $(BUILD)/test/package
$(PACKAGE_TEST)/bin/slopcrypto-test: $(SLOPCRYPTO_TEST_OBJ) $(RECIPE_TREE)/lib/libslopcrypto.a \
                                     $(SLOPLIBC_START) $(SLOPLIBC_LIB)
	@rm -rf $(PACKAGE_TEST)
	@mkdir -p $(@D) $(PACKAGE_TEST)/lib $(PACKAGE_TEST)/obj/slopcrypto/src
	@cp $(RECIPE_TREE)/lib/libslopcrypto.a $(PACKAGE_TEST)/lib/
	@cd $(PACKAGE_TEST)/obj/slopcrypto/src && $(AR) x $(abspath $(RECIPE_TREE)/lib/libslopcrypto.a)
	@$(BUILD_STEP) $(LOGS)/link-slopcrypto-test-package.log \
	    $(CC) $(LDFLAGS) -Wl,-Map=$@.map -o $@ $^
	@$(BUILD_STEP) $(LOGS)/audit-slopcrypto-test-package.log \
	    $(PYTHON) $(ELF_AUDIT) --map $@.map $@

.PHONY: package-test
CHECK_TARGETS += package-test
package-test: $(PACKAGE_TEST)/bin/slopcrypto-test
	@BUILD="$(PACKAGE_TEST)" SLOPLIBC_LIB="$(SLOPLIBC_LIB)" SLOPCRYPTO_TEST_BINS=slopcrypto-test \
	    SLOPCRYPTO_TEST_ARCHIVES=libslopcrypto.a \
	    SLOPCRYPTO_BRANCH_LIST=scripts/tests/slopcrypto-branches-slopcc.txt \
	    scripts/tests/slopcrypto-test.sh
