# Opens a shop's window in the middle of a cutscene: the merchant says
# hello (a DialogueStep), then this step shows what they sell. The scene
# goes on when the player leaves the shop.
#
# Buying and selling are plain logic (Shop, core/inventory/shop.gd): the
# window only shows the lists and calls it.
class_name OpenShopStep
extends CutsceneStep

@export var shop: ShopData
