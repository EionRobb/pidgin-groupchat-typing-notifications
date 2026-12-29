PIDGIN_TREE_TOP ?= ../pidgin-2.10.11
PIDGIN3_TREE_TOP ?= ../pidgin-main
LIBPURPLE_DIR ?= $(PIDGIN_TREE_TOP)/libpurple
PIDGIN_DIR ?= $(PIDGIN_TREE_TOP)/pidgin
WIN32_DEV_TOP ?= $(PIDGIN_TREE_TOP)/../win32-dev

WIN32_CC ?= $(WIN32_DEV_TOP)/mingw-4.7.2/bin/gcc

PKG_CONFIG ?= pkg-config
DIR_PERM = 0755
LIB_PERM = 0755
FILE_PERM = 0644
MAKENSIS ?= makensis
XGETTEXT ?= xgettext

CFLAGS ?= -O2 -g -pipe
LDFLAGS ?=

# Do some nasty OS and purple version detection
ifeq ($(OS),Windows_NT)
  #only defined on 64-bit windows
  PROGFILES32 = ${ProgramFiles(x86)}
  ifndef PROGFILES32
    PROGFILES32 = $(PROGRAMFILES)
  endif
  GROUPTYPING_TARGET = grouptyping.dll
  GROUPTYPING_DEST = "$(PROGFILES32)/Pidgin/plugins"
  MAKENSIS = "$(PROGFILES32)/NSIS/makensis.exe"
else

  UNAME_S := $(shell uname -s)

  #.. There are special flags we need for OSX
  ifeq ($(UNAME_S), Darwin)
    #
    #.. /opt/local/include and subdirs are included here to ensure this compiles
    #   for folks using Macports.  I believe Homebrew uses /usr/local/include
    #   so things should "just work".  You *must* make sure your packages are
    #   all up to date or you will most likely get compilation errors.
    #
    INCLUDES = -I/opt/local/include -lz $(OS)

    CC ?= gcc
  else
    INCLUDES =
    CC ?= gcc
  endif

  ifeq ($(shell $(PKG_CONFIG) --exists pidgin 2>/dev/null && echo "true"),)
    GROUPTYPING_TARGET = FAILNOPIDGIN
    GROUPTYPING_DEST =
  else
    GROUPTYPING_TARGET = grouptyping.so
    GROUPTYPING_DEST = $(DESTDIR)`$(PKG_CONFIG) --variable=plugindir pidgin`
  endif
endif

WIN32_GLIB_TOP ?= $(WIN32_DEV_TOP)/glib-2.28.8
WIN32_GTK_TOP ?= $(WIN32_DEV_TOP)/gtk_2_0-2.14

WIN32_CFLAGS = \
	-I$(WIN32_GLIB_TOP)/include \
	-I$(WIN32_GLIB_TOP)/include/glib-2.0 \
	-I$(WIN32_GLIB_TOP)/lib/glib-2.0/include \
	-I$(WIN32_GTK_TOP)/include \
	-I$(WIN32_GTK_TOP)/include/gtk-2.0 \
	-I$(WIN32_GTK_TOP)/lib/gtk-2.0/include \
	-I$(WIN32_GTK_TOP)/include/cairo \
	-I$(WIN32_GTK_TOP)/include/pango-1.0 \
	-I$(WIN32_GTK_TOP)/include/atk-1.0 \
	-I$(WIN32_GTK_TOP)/include/gdk-pixbuf-2.0 \
	-DENABLE_NLS \
	-DPACKAGE_VERSION='"$(PLUGIN_VERSION)"' \
	-Wall -Wextra -Werror -Wno-deprecated-declarations -Wno-unused-parameter -fno-strict-aliasing -Wformat -Wno-sign-compare

WIN32_LDFLAGS = \
	-L$(WIN32_GLIB_TOP)/lib \
	-L$(WIN32_GTK_TOP)/lib \
	-lpurple -lpidgin -lintl -lglib-2.0 -lgtk-win32-2.0 -lgobject-2.0 -g -ggdb -static-libgcc -lz

WIN32_PIDGIN2_CFLAGS = \
	-I$(PIDGIN_TREE_TOP)/libpurple/win32 \
	-I$(PIDGIN_TREE_TOP)/pidgin/win32 \
	-I$(PIDGIN_TREE_TOP)/libpurple \
	-I$(PIDGIN_TREE_TOP)/pidgin \
	-I$(PIDGIN_TREE_TOP) \
	$(WIN32_CFLAGS)

WIN32_PIDGIN2_LDFLAGS = \
	-L$(PIDGIN_TREE_TOP)/libpurple \
	-L$(PIDGIN_TREE_TOP)/pidgin \
	$(WIN32_LDFLAGS)

C_FILES = \
	grouptyping.c
PURPLE_C_FILES := $(C_FILES)

PIDGIN_CFLAGS ?= $(shell $(PKG_CONFIG) pidgin purple glib-2.0 gtk+-2.0 --cflags)
PIDGIN_LIBS ?= $(shell $(PKG_CONFIG) pidgin purple glib-2.0 gtk+-2.0 --libs)

.PHONY: all install FAILNOPIDGIN clean translations

all: $(GROUPTYPING_TARGET)

grouptyping.so: $(PURPLE_C_FILES)
	$(CC) -fPIC $(CFLAGS) -shared -o $@ $^ $(LDFLAGS) $(PIDGIN_CFLAGS) $(PIDGIN_LIBS) $(INCLUDES) -g -ggdb

grouptyping.dll: $(PURPLE_C_FILES)
	$(WIN32_CC) -shared -o $@ $^ $(WIN32_PIDGIN2_CFLAGS) $(WIN32_PIDGIN2_LDFLAGS)

install: $(GROUPTYPING_TARGET)
	mkdir -m $(DIR_PERM) -p $(GROUPTYPING_DEST)
	install -m $(LIB_PERM) -p $(GROUPTYPING_TARGET) $(GROUPTYPING_DEST)

translations: po/pidgin-grouptyping.pot

po/pidgin-grouptyping.pot: $(PURPLE_C_FILES)
	$(XGETTEXT) $^ -k_ --no-location -o $@

po/%.po: po/pidgin-grouptyping.pot
	msgmerge $@ po/pidgin-grouptyping.pot > tmp-$*
	mv -f tmp-$* $@

po/%.mo: po/%.po
	msgfmt -o $@ $^

%-locale-install: po/%.mo
	install -D -m $(FILE_PERM) -p po/$(*F).mo $(LOCALEDIR)/$(*F)/LC_MESSAGES/pidgin-grouptyping.mo

FAILNOPIDGIN:
	echo "You need Pidgin and libpurple development headers installed to be able to compile this plugin"

clean:
	rm -f $(GROUPTYPING_TARGET) grouptyping.so grouptyping.dll
