TARGET := iphone:clang:latest:15.0
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = MyTikTokMod

MyTikTokMod_FILES = Tweak.x
MyTikTokMod_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/tweak.mk
