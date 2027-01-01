library WoWReforgedCommandButtons initializer Init requires WoWReforgedClasses

globals
    constant integer ABILITY_ID_COMMAND_BUTTONS = 'A1X3'
    constant integer ABILITY_ATTACK = 'A1X6'
    constant integer ABILITY_PATROL = 'A1X7'
    constant integer ABILITY_MOVE = 'A1X4'
    constant integer ABILITY_STOP = 'A1X5'
    constant integer ABILITY_HOLD_POSITION = 'A0JY'
    constant integer ABILITY_HERO_SKILLS = 'A1X9'
    constant integer ABILITY_ROTATE = 'A0XW'

    private trigger channelTrigger = CreateTrigger()
    private trigger enterTrigger = CreateTrigger()
endglobals

function AddCommandButtonsForced takes unit whichUnit returns nothing
    //call BJDebugMsg("Add ability " + GetObjectName(ABILITY_ID_COMMAND_BUTTONS) + " to " + GetUnitName(whichUnit))
    call UnitAddAbility(whichUnit, ABILITY_ID_COMMAND_BUTTONS)
    call UnitMakeAbilityPermanent(whichUnit, true, ABILITY_ID_COMMAND_BUTTONS)
endfunction

function AddCommandButtons takes unit whichUnit returns boolean
    //call BJDebugMsg("Try to add command buttons to unit " + GetUnitName(whichUnit))
    if (GetUnitAbilityLevel(whichUnit, ABILITY_ID_COMMAND_BUTTONS) > 0) then
        return false
    endif
    if (GetUnitTypeId(whichUnit) == BACKPACK) then
        return false
    endif
    if (GetUnitAbilityLevel(whichUnit, 'Aro1') > 0) then
        return false
    endif
    if (GetUnitAbilityLevel(whichUnit, 'Aro2') > 0) then
        return false
    endif
    if (GetUnitMoveSpeed(whichUnit) <= 0.00) then
        return false
    endif
    if (GetOwningPlayer(whichUnit) == Player(PLAYER_NEUTRAL_PASSIVE) and GetUnitAbilityLevel(whichUnit, 'Avul') > 0 and GetHeroClass(GetUnitTypeId(whichUnit)) == CLASS_NONE) then
        return false
    endif
    if (IsUnitType(whichUnit, UNIT_TYPE_STRUCTURE) and BlzGetUnitIntegerField(whichUnit, UNIT_IF_MOVE_TYPE) == 0) then
        return false
    endif
    call AddCommandButtonsForced(whichUnit)
    return true
endfunction

function RemoveCommandButtons takes unit whichUnit returns nothing
    call UnitRemoveAbility(whichUnit, ABILITY_ID_COMMAND_BUTTONS)
endfunction

private function ReaddCommandButtons takes unit whichUnit returns nothing
    call RemoveCommandButtons(whichUnit)
    call AddCommandButtonsForced(whichUnit)
endfunction

private function GetSelectedControlledUnits takes unit caster returns group
    local player owner = GetOwningPlayer(caster)
    local group g = CreateGroup()
    local unit u = null
    local integer i = 0
    local integer max = 0
    call GroupAddUnit(g, caster)
    call BJDebugMsg("GetSelectedControlledUnits before for caster " + GetUnitName(caster))
    set bj_wantDestroyGroup = true
    call GroupAddGroup(GetUnitsSelectedAll(GetOwningPlayer(caster)), g) // Calls SyncSelections. Never call this in a trigger condition or a timer callback function.
    set max = BlzGroupGetSize(g)
    call BJDebugMsg("GetSelectedControlledUnits " + I2S(max) + " for caster " + GetUnitName(caster))
    loop
        exitwhen (i >= max)
        set u = BlzGroupUnitAt(g, i)
        if (GetOwningPlayer(u) != owner and not GetPlayerAlliance(GetOwningPlayer(u), owner, ALLIANCE_SHARED_CONTROL)) then
            call GroupRemoveUnit(g, u)
            set max = BlzGroupGetSize(g)
        else
            set i = i + 1
        endif
        set u = null
    endloop
    set owner = null
    return g
endfunction

private function OrderImmediate takes unit caster, string order returns nothing
    local group g = GetSelectedControlledUnits(caster)
    call BJDebugMsg("Immediate order for " + GetUnitName(caster) + " " + order + " with group size " + I2S(BlzGroupGetSize(g)))
    call GroupImmediateOrder(g, order)
    call GroupClear(g)
    call DestroyGroup(g)
    set g = null
endfunction

private function OrderTarget takes unit caster, string order, widget targetWidget returns nothing
    local group g = GetSelectedControlledUnits(caster)
    call BJDebugMsg("Target order for " + GetUnitName(caster) + " " + order + " with group size " + I2S(BlzGroupGetSize(g)))
    call GroupTargetOrder(g, order, targetWidget)
    call GroupClear(g)
    call DestroyGroup(g)
    set g = null
endfunction

private function OrderPoint takes unit caster, string order, real x, real y returns nothing
    local group g = GetSelectedControlledUnits(caster)
    call BJDebugMsg("Point order for " + GetUnitName(caster) + " " + order + " (" + R2S(x) + "|" + R2S(y) + ") with group size " + I2S(BlzGroupGetSize(g)))
    call GroupPointOrder(g, order, x, y)
    call GroupClear(g)
    call DestroyGroup(g)
    set g = null
endfunction

private function TriggerConditionChannel takes nothing returns boolean
    local integer abilityId = GetSpellAbilityId()
    if (abilityId == ABILITY_STOP) then
        call IssueImmediateOrder(GetTriggerUnit(), "stop")
    elseif (abilityId == ABILITY_HOLD_POSITION) then
        call IssueImmediateOrder(GetTriggerUnit(), "holdposition")
    elseif (abilityId == ABILITY_HERO_SKILLS) then
        if (IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO)) then
            call ResetUnitAnimation(GetTriggerUnit())
            call IssueImmediateOrderById(GetTriggerUnit(), 852000)
        else
            call SimError(GetOwningPlayer(GetTriggerUnit()), GetLocalizedString("UNIT_IS_NO_HERO"))
        endif
    elseif (abilityId == ABILITY_ROTATE) then
        call SetUnitFacingTimed(GetTriggerUnit(), ModuloReal((GetUnitFacing(GetTriggerUnit()) + 15.00), 360.00), 0)
    endif
    return true
endfunction

private function TriggerActionChannel takes nothing returns nothing
    local integer abilityId = GetSpellAbilityId()
    // In trigger action because of GetUnitsSelectedAll.
    if (abilityId == ABILITY_ATTACK) then
        call BJDebugMsg("Attack")
        if (GetSpellTargetUnit() != null) then
            call OrderTarget(GetTriggerUnit(), "attack", GetSpellTargetUnit())
        else
            if (GetSpellTargetDestructable() != null) then
                call OrderTarget(GetTriggerUnit(), "attack", GetSpellTargetDestructable())
            else
                call OrderPoint(GetTriggerUnit(), "attack", GetSpellTargetX(), GetSpellTargetY())
            endif
        endif
    elseif (abilityId == ABILITY_PATROL) then
        call BJDebugMsg("Patrol")
        if (GetSpellTargetUnit() != null) then
            call OrderTarget(GetTriggerUnit(), "smart", GetSpellTargetUnit())
        else
            if (GetSpellTargetDestructable() != null) then
                call OrderTarget(GetTriggerUnit(), "smart", GetSpellTargetDestructable())
            else
                call OrderPoint(GetTriggerUnit(), "patrol", GetSpellTargetX(), GetSpellTargetY())
            endif
        endif
    elseif (abilityId == ABILITY_MOVE) then
        call BJDebugMsg("Move")
        if (GetSpellTargetUnit() != null) then
            call OrderTarget(GetTriggerUnit(), "move", GetSpellTargetUnit())
        else
            if (GetSpellTargetDestructable() != null) then
                call OrderTarget(GetTriggerUnit(), "smart", GetSpellTargetDestructable())
            else
                call OrderPoint(GetTriggerUnit(), "move", GetSpellTargetX(), GetSpellTargetY())
            endif
        endif
    elseif (abilityId == ABILITY_STOP) then
        call ResetUnitAnimation(GetTriggerUnit())
        call OrderImmediate(GetTriggerUnit(), "stop")
    elseif (abilityId == ABILITY_HOLD_POSITION) then
        call ResetUnitAnimation(GetTriggerUnit())
        call OrderImmediate(GetTriggerUnit(), "holdposition")
    endif
endfunction

private function TriggerConditionEnter takes nothing returns boolean
    call AddCommandButtons(GetTriggerUnit())
    return false
endfunction

private function Init takes nothing returns nothing
    call TriggerRegisterAnyUnitEventBJ(channelTrigger, EVENT_PLAYER_UNIT_SPELL_CHANNEL)
    call TriggerAddCondition(channelTrigger, Condition(function TriggerConditionChannel))
    call TriggerAddAction(channelTrigger, function TriggerActionChannel)

    call TriggerRegisterEnterRectSimple(enterTrigger, GetPlayableMapRect())
    call TriggerAddCondition(enterTrigger, Condition(function TriggerConditionEnter))
endfunction

endlibrary
