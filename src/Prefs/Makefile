TARGET := iphone:clang:16.5:14.0
ARCHS := arm64
# Existing clicker binary is arm64 only; Preferences runs as arm64 on RootHide iOS 17.2.1.
THEOS_PACKAGE_SCHEME = roothide
include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = LaoBeiBeiClickerPrefs

LaoBeiBeiClickerPrefs_FILES = src/LBBRootListController.m
LaoBeiBeiClickerPrefs_FRAMEWORKS = UIKit Foundation
LaoBeiBeiClickerPrefs_PRIVATE_FRAMEWORKS = Preferences
LaoBeiBeiClickerPrefs_CFLAGS = -fobjc-arc -fblocks -Wno-deprecated-declarations
LaoBeiBeiClickerPrefs_INSTALL_PATH = /Library/PreferenceBundles
LaoBeiBeiClickerPrefs_RESOURCE_DIRS = Resources

include $(THEOS_MAKE_PATH)/bundle.mk
