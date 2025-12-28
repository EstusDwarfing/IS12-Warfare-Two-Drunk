// Cargo Discount System for Logistics Lieutenant
// Generates random discounts at round start, visible only to Logistics Lieutenant role

/// Global list storing discounted items: list("Item Name" = discount_percent)
GLOBAL_LIST_EMPTY(cargo_discounts)

/// Excluded categories that should never receive discounts
#define DISCOUNT_EXCLUDED_CATEGORIES list("Units", "Artillery")

/// Minimum discount percentage
#define DISCOUNT_MIN 15

/// Maximum discount percentage
#define DISCOUNT_MAX 50

/// Minimum number of items to discount
#define DISCOUNT_ITEMS_MIN 3

/// Maximum number of items to discount
#define DISCOUNT_ITEMS_MAX 5

/// Called at round start (from SSwarfare.Initialize) to generate random discounts
/proc/generate_cargo_discounts()
	GLOB.cargo_discounts = list()

	// Find both team's cargo machines
	var/obj/machinery/kaos/cargo_machine/red/red_machine = locate() in world
	var/obj/machinery/kaos/cargo_machine/blue/blue_machine = locate() in world

	if(!red_machine || !blue_machine)
		return
	if(!red_machine.products || !blue_machine.products)
		return

	// Build list of item names from each team
	var/list/red_items = list()
	var/list/blue_items = list()

	for(var/list/product in red_machine.products)
		var/category = product["category"]
		if(category in DISCOUNT_EXCLUDED_CATEGORIES)
			continue
		if(product["name"])
			red_items += product["name"]

	for(var/list/product in blue_machine.products)
		var/category = product["category"]
		if(category in DISCOUNT_EXCLUDED_CATEGORIES)
			continue
		if(product["name"])
			blue_items += product["name"]

	// Only include items that exist in BOTH teams (excludes team-specific items)
	var/list/eligible_items = list()
	for(var/item_name in red_items)
		if(item_name in blue_items)
			eligible_items += item_name

	if(!length(eligible_items))
		return

	// No seed needed - this proc runs once at round start, so both teams
	// naturally get the same discounts from the shared GLOB.cargo_discounts list

	// Shuffle the list and pick 3-5 items
	var/list/shuffled = shuffle(eligible_items)
	var/discount_count = rand(DISCOUNT_ITEMS_MIN, DISCOUNT_ITEMS_MAX)

	for(var/i = 1 to min(discount_count, length(shuffled)))
		var/item_name = shuffled[i]
		var/discount = rand(DISCOUNT_MIN, DISCOUNT_MAX)
		GLOB.cargo_discounts[item_name] = discount

/// Checks if user is a Logistics Lieutenant (Red or Blue)
/// Captain is explicitly NOT included
/proc/is_logistics_lieutenant(mob/user)
	if(!ishuman(user))
		return FALSE
	var/mob/living/carbon/human/H = user
	if(!H.mind)
		return FALSE
	return (H.mind.assigned_role in list("Red Logistics Lieutenant", "Blue Logistics Lieutenant"))

/// Returns the discounted price for an item, rounded to nearest integer
/// Returns the original price if no discount applies
/proc/get_discounted_price(item_name, original_price, mob/user)
	if(!is_logistics_lieutenant(user))
		return original_price
	if(!(item_name in GLOB.cargo_discounts))
		return original_price
	var/discount = GLOB.cargo_discounts[item_name]
	var/discounted = original_price * (100 - discount) / 100
	return round(discounted)  // Round to nearest integer

/// Returns the discount percentage for an item, or 0 if not discounted
/proc/get_item_discount(item_name, mob/user)
	if(!is_logistics_lieutenant(user))
		return 0
	if(!(item_name in GLOB.cargo_discounts))
		return 0
	return GLOB.cargo_discounts[item_name]
