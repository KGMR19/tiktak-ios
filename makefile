TARGET := iphone:clang:latest:15.0
ARCHS = arm64
FINALPACKAGE = 1

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = TikTak

TikTak_FILES = Tweak.x
TikTak_CFLAGS = -fobjc-arc -O2 -Wall
TikTak_LDFLAGS = -Wl,-dead_strip_dylibs
TikTak_FRAMEWORKS = UIKit Foundation

include $(THEOS_MAKE_PATH)/tweak.mk
