TARGET := iphone:clang:latest:15.0
ARCHS = arm64 arm64e

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = TimeUnlock17Prefs
TimeUnlock17Prefs_FILES = TURootListController.m
TimeUnlock17Prefs_FRAMEWORKS = UIKit
TimeUnlock17Prefs_PRIVATE_FRAMEWORKS = Preferences
TimeUnlock17Prefs_INSTALL_PATH = /Library/PreferenceBundles
TimeUnlock17Prefs_CFLAGS = -fobjc-arc
TimeUnlock17Prefs_LDFLAGS = -F$(CURDIR)/Frameworks

include $(THEOS_MAKE_PATH)/bundle.mk
