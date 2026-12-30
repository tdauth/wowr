// New version of PagedButtons:
// - Shop dummy unit per player, so every player can change the page for him/herself.
// - Shop types created globally, shops only store the dummy shop and page per player.
// - No support for replenishing to keep it simple.
//
// constant native GetPlayerTechMaxAllowed takes player whichPlayer, integer techid returns integer
// GetPlayerTechMaxAllowed returns -1 means not available and the button won't be shown for a player in any shop?
library PagedButtons initializer Init requires OnUnitRemoval

globals
    public constant integer UNIT_NEXT_PAGE = 'h0G2'
    public constant integer UNIT_PREVIOUS_PAGE = 'h0G1'

    public constant integer BUTTON_TYPE_UNIT = 0
    public constant integer BUTTON_TYPE_ITEM = 1
    public constant integer BUTTON_TYPE_ABILITY = 2
    public constant integer BUTTON_TYPE_SPACER = 3

    public constant integer ABILITY_INVULNERABLE = 'Avul'
    public constant integer ABILITY_LOCUST = 'Aloc'
    public constant integer ABILITY_SELL_ITEMS = 'Asld'
    public constant integer ABILITY_SELL_UNITS = 'Asud'
    public constant integer ABILITY_SELECT_UNIT = 'Ane2'
    // Dummy shop per player which gets Locust, Invulnerable, Select Unit and Sell Units, Sell Items. It is selected when the corresponding player selects the actual shop.
    public constant integer UNIT_DUMMY = 'h02M'

    private hashtable h = InitHashtable()
endglobals

struct Button
    integer whichType
    integer id

    method show takes unit shop returns nothing
        if (this.whichType == BUTTON_TYPE_UNIT) then
            call AddUnitToStock(shop, this.id, 1, 1)
        elseif (this.whichType == BUTTON_TYPE_ITEM) then
            call AddItemToStock(shop, this.id, 1, 1)
        elseif (this.whichType == BUTTON_TYPE_ABILITY) then
            call UnitAddAbility(shop, this.id)
        else
            call BJDebugMsg("Unknown type " + I2S(this.whichType) + " for instance " + I2S(this))
        endif
    endmethod

    method hide takes unit shop returns nothing
        if (this.whichType == BUTTON_TYPE_UNIT) then
            call RemoveUnitFromStock(shop, this.id)
        elseif (this.whichType == BUTTON_TYPE_ITEM) then
            call RemoveItemFromStock(shop, this.id)
        elseif (this.whichType == BUTTON_TYPE_ABILITY) then
            call UnitRemoveAbility(shop, this.id)
        else
            call BJDebugMsg("Unknown type " + I2S(this.whichType) + " for instance " + I2S(this))
        endif
    endmethod

    static method create takes integer whichType, integer id returns thistype
        local thistype this = thistype.allocate()
        set this.whichType = whichType
        set this.id = id
        return this
    endmethod
endstruct

struct Page
    private string name
    private Button buttons
    private integer buttonsCounter

    method addButton takes integer whichType, integer id returns Button
        local Button b = Button.create(whichType, id)
        set this.buttons[this.buttonsCounter] = b
        set this.buttonsCounter = this.buttonsCounter + 1
        return b
    endmethod

    static method create takes string name returns thistype
        local thistype this = thistype.allocate()
        set this.name = name
        return this
    endmethod
endstruct

// Types are globally unique and can be referred by multiple shops.
struct Type
    private Page array pages
    private integer pagesCounter

    method addPage takes string name returns Page
        local Page page = Page.create(name)
        set this.pages[this.pagesCounter] = page
        set this.pagesCounter = this.pagesCounter + 1
        return page
    endmethod
endstruct

// Instance per shop building on the map with paged buttons. Stored in the hashtable with the handle ID of the shop unit.
struct Shop
    private unit shop
    private Type t
    private integer array playerPages[bj_MAX_PLAYERS]
    private unit array playerDummy[bj_MAX_PLAYERS]

    method setCurrentPageForPlayer takes player whichPlayer, integer currentPage returns nothing
        local integer playerId = GetPlayerId(whichPlayer)
        local Page p = t.pages[this.playerPages[playerId]]
        local integer i = 0
        local integer max = p.buttonsCounter
        loop
            exitwhen (i >= max)
            if (this.playerDummy[playerId] != null) then
                call p.buttons[i].hide(this.playerDummy[playerId])
            endif
            set i = i + 1
        endloop
    endmethod

    method setCurrentPageForAll takes integer page returns nothing
        local integer i = 0
        loop
            exitwhen (i >= bj_MAX_PLAYERS)
            if (this.playerDummy[i] != null) then
                call this.setCurrentPageForPlayer(Player(i), page)
            endif
            set i = i + 1
        endloop
    endmethod

    private method createDummies takes force f returns nothing
        local integer i = 0
        loop
            exitwhen (i >= bj_MAX_PLAYERS)
            if (IsPlayerInForce(Player(i), f)) then
                set this.playerDummy[i] = CreateUnit(Player(i), UNIT_DUMMY, GetUnitX(this.shop), GetUnitY(this.shop), bj_FACE)
                call UnitAddAbility(this.playerDummy[i], ABILITY_INVULNERABLE)
                call UnitAddAbility(this.playerDummy[i], ABILITY_LOCUST)
                call UnitAddAbility(this.playerDummy[i], ABILITY_SELL_ITEMS)
                call UnitAddAbility(this.playerDummy[i], ABILITY_SELL_UNITS)
                call UnitAddAbility(this.playerDummy[i], ABILITY_SELECT_UNIT)
                call AddUnitToStock(this.playerDummy[i], UNIT_NEXT_PAGE, 1, 1)
                call AddUnitToStock(this.playerDummy[i], UNIT_PREVIOUS_PAGE, 1, 1)
            endif
            set i = i + 1
        endloop
    endmethod

    static method create takes unit shop, Type t, force f returns thistype
        local thistype this = thistype.allocate()
        set this.shop = shop
        set this.t = t
        call this.createDummies(f)

        return this
    endmethod

    method onDestroy takes nothing returns nothing
        local integer i = 0
        loop
            exitwhen (i >= bj_MAX_PLAYERS)
            if (this.playerDummy[i] != null) then
                call RemoveUnit(this.playerDummy[i])
                set this.playerDummy[i] = null
            endif
            set i = i + 1
        endloop
    endmethod
endstruct

function AddPagedButtons takes nothing returns Type
    return Type.create()
endfunction

function AddPagedButtonsPage takes Type t, string name returns Page
    return t.addPage(name)
endfunction

function AddPagedButtonsUnit takes Type t, integer id returns nothing
    call t.addButton(BUTTON_TYPE_UNIT, id)
endfunction

function AddPagedButtonsItem takes Type t, integer id returns nothing
    call t.addButton(BUTTON_TYPE_ITEM, id)
endfunction

function AddPagedButtonsAbility takes Type t, integer id returns nothing
    call t.addButton(BUTTON_TYPE_ABILITY, id)
endfunction

function AddPagedButtonsSpacer takes Type t returns nothing
    call t.addButton(BUTTON_TYPE_SPACER, 0)
endfunction

function GetUnitPagedButtonsShop takes unit whichUnit returns Shop
    return LoadInteger(h, GetHandleId(whichUnit), 0)
endfunction

function IsUnitPagedButtonsShop takes unit whichUnit returns boolean
    return GetUnitPagedButtonsShop(whichUnit) != 0
endfunction

function EnablePagedButtonsShop takes unit shop, Type t, force f returns nothing
    local Shop s = Shop.create(shop, t, f)
    call SaveInteger(h, GetHandleId(shop), 0, s)
    call s.setPage(0)
endfunction

function DisablePagedButtonsShop takes unit shop returns nothing
    local Shop s = GetUnitPagedButtonsShop(shop)
    if (s != 0) then
        call s.destroy()
        call FlushChildHashtable(h, GetHandleId(shop), 0)
    endif
endfunction

private function Init takes nothing returns nothing
    call OnUnitRemoval(DisablePagedButtonsShop)
endfunction

endlibrary
