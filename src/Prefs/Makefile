TARGET := iphone:clang:16.5:14.0
ARCHS := arm64e
THEOS_PACKAGE_SCHEME = roothide
include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = LaoBeiBeiClickerPrefs
LaoBeiBeiClickerPrefs_FILES = src/LBBRootListController.m
LaoBeiBeiClickerPrefs_FRAMEWORKS = UIKit Foundation
LaoBeiBeiClickerPrefs_PRIVATE_FRAMEWORKS = Preferences
LaoBeiBeiClickerPrefs_CFLAGS = -fobjc-arc -fblocks -fptrauth-abi-version=0 -Wno-deprecated-declarations
LaoBeiBeiClickerPrefs_INSTALL_PATH = /Library/PreferenceBundles
LaoBeiBeiClickerPrefs_RESOURCE_DIRS = Resources
include $(THEOS_MAKE_PATH)/bundle.mk
