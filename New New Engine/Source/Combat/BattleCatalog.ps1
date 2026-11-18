using namespace System
using namespace System.Collections.Generic
using namespace System.IO

Set-StrictMode -Version Latest





###############################################################################
#
# BATTLE CATALOG
#
# DATA-DRIVEN FACTORY PROVIDING CURATED BATTLE ACTIONS, 3-SLOT EQUIPMENT,
# PRESET PLAYER PARTY MEMBERS, AND THE SEVEN ENEMY SPECIES WITH JSON SPRITES.
#
###############################################################################

Class BattleCatalog {
    Static [String]$EnemyImageDirectory = ''
    Static [Hashtable]$ImageCache        = @{}

    Static [String]ResolveEnemyImageDirectory() {
        If(([String]::IsNullOrEmpty([BattleCatalog]::EnemyImageDirectory) -EQ $false) -AND ((Test-Path -Path [BattleCatalog]::EnemyImageDirectory) -EQ $true)) {
            Return [BattleCatalog]::EnemyImageDirectory
        }

        [String[]]$Candidates = @(
            (Join-Path -Path (Get-Location).Path -ChildPath 'New New Engine\Resources\ImageData\Enemies'),
            (Join-Path -Path (Get-Location).Path -ChildPath 'Resources\ImageData\Enemies')
        )

        Foreach($Candidate in $Candidates) {
            If((Test-Path -Path $Candidate) -EQ $true) {
                [BattleCatalog]::EnemyImageDirectory = $Candidate

                Return $Candidate
            }
        }

        Return ''
    }

    Static [EnemyEntityImage]GetEnemyImage(
        [String]$SpeciesName,
        [ATCoordinates]$Origin
    ) {
        [ATCoordinates]$SafeOrigin = ($null -EQ $Origin) ? [ATCoordinates]::new(2, 43) : $Origin
        [String]$ImageDir          = [BattleCatalog]::ResolveEnemyImageDirectory()
        [String]$JsonFileName      = "EEI$($SpeciesName).json"
        [String]$FullPath          = ([String]::IsNullOrEmpty($ImageDir) -EQ $false) ? (Join-Path -Path $ImageDir -ChildPath $JsonFileName) : ''

        If(([String]::IsNullOrEmpty($FullPath) -EQ $false) -AND ((Test-Path -Path $FullPath) -EQ $true)) {
            [String]$CacheKey = "$($SpeciesName)@$($SafeOrigin.Row.Value),$($SafeOrigin.Column.Value)"

            If([BattleCatalog]::ImageCache.ContainsKey($CacheKey) -EQ $false) {
                [BattleCatalog]::ImageCache[$CacheKey] = [EEIInternalBase]::new($FullPath, $SafeOrigin)
            }

            Return ([EnemyEntityImage][BattleCatalog]::ImageCache[$CacheKey])
        }

        Return [EEIEmpty]::new()
    }

    Static [BattleAction]NewActionDef(
        [String]$Id,
        [String]$Name,
        [String]$Description,
        [BattleActionType]$Type,
        [BattleTargetScope]$TargetScope,
        [Int]$MaxUses,
        [Int]$EffectValue,
        [Double]$Chance,
        [StatId]$TargetStat,
        [Int]$AugmentDuration,
        [StatusAilment]$InflictedAilment
    ) {
        [BattleAction]$Action     = [BattleAction]::new()
        $Action.Id               = $Id
        $Action.Name             = $Name
        $Action.Description      = $Description
        $Action.Type             = $Type
        $Action.TargetScope      = $TargetScope
        $Action.Uses             = [ClampableInt]::new($MaxUses, 0, $MaxUses)
        $Action.EffectValue      = $EffectValue
        $Action.Chance           = $Chance
        $Action.TargetStat       = $TargetStat
        $Action.AugmentDuration  = $AugmentDuration
        $Action.InflictedAilment = $InflictedAilment

        Return $Action
    }

    Static [Dictionary[String, BattleAction]]GetActionCatalog() {
        [Dictionary[String, BattleAction]]$Catalog = [Dictionary[String, BattleAction]]::new([StringComparer]::OrdinalIgnoreCase)

        [BattleAction[]]$Defs = @(
            ([BattleCatalog]::NewActionDef('punch',        'Punch',        'A reliable physical punch.',                [BattleActionType]::Physical,         [BattleTargetScope]::EnemySingle, 20, 35, 1.00, [StatId]::Attack,  0, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('kick',         'Heavy Kick',   'A forceful kick with high impact.',       [BattleActionType]::Physical,         [BattleTargetScope]::EnemySingle, 12, 52, 0.94, [StatId]::Attack,  0, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('quick_slash',  'Quick Slash',  'A swift blade strike.',                   [BattleActionType]::Physical,         [BattleTargetScope]::EnemySingle, 15, 42, 0.98, [StatId]::Attack,  0, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('bite',         'Feral Bite',   'Lunges with sharp fangs.',                [BattleActionType]::Physical,         [BattleTargetScope]::EnemySingle, 16, 36, 0.96, [StatId]::Attack,  0, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('wing_rake',    'Wing Rake',    'Slashes swiftly with bladed wings.',      [BattleActionType]::Physical,         [BattleTargetScope]::EnemySingle, 12, 44, 0.92, [StatId]::Attack,  0, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('flame_punch',  'Flame Punch',  'A fire-imbued strike.',                   [BattleActionType]::ElementalFire,    [BattleTargetScope]::EnemySingle, 10, 56, 0.98, [StatId]::Attack,  0, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('fireball',     'Fireball',     'Hurls an explosive sphere of flame.',     [BattleActionType]::ElementalFire,    [BattleTargetScope]::EnemySingle, 6,  80, 0.92, [StatId]::Attack,  0, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('aqua_jet',     'Aqua Jet',     'Launches a pressurized stream of water.', [BattleActionType]::ElementalWater,   [BattleTargetScope]::EnemySingle, 10, 56, 0.98, [StatId]::Attack,  0, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('tidal_wave',   'Tidal Surge',  'Crashes a torrent over the target.',      [BattleActionType]::ElementalWater,   [BattleTargetScope]::EnemySingle, 6,  80, 0.92, [StatId]::Attack,  0, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('rock_throw',   'Stone Strike', 'Hurls jagged stone at the foe.',          [BattleActionType]::ElementalEarth,   [BattleTargetScope]::EnemySingle, 10, 56, 0.96, [StatId]::Attack,  0, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('quake',        'Earth Shatter','Splits the ground beneath the enemy.',    [BattleActionType]::ElementalEarth,   [BattleTargetScope]::EnemySingle, 6,  82, 0.90, [StatId]::Attack,  0, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('wind_slash',   'Gale Slash',   'Cuts with compressed blades of air.',     [BattleActionType]::ElementalWind,    [BattleTargetScope]::EnemySingle, 10, 56, 0.98, [StatId]::Attack,  0, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('tempest',      'Tempest',      'Summons a slicing cyclone.',              [BattleActionType]::ElementalWind,    [BattleTargetScope]::EnemySingle, 6,  80, 0.92, [StatId]::Attack,  0, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('holy_bolt',    'Holy Ray',     'Pierces evil with radiant light.',        [BattleActionType]::ElementalLight,   [BattleTargetScope]::EnemySingle, 8,  66, 0.98, [StatId]::Attack,  0, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('dark_pulse',   'Shadow Pulse', 'Unleashes a wave of void energy.',        [BattleActionType]::ElementalDark,    [BattleTargetScope]::EnemySingle, 8,  66, 0.95, [StatId]::Attack,  0, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('ice_shard',    'Ice Shard',    'Fires razor-sharp icicles.',              [BattleActionType]::ElementalIce,     [BattleTargetScope]::EnemySingle, 10, 56, 0.98, [StatId]::Attack,  0, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('blizzard',     'Frost Nova',   'Engulfs the foe in freezing wind.',       [BattleActionType]::ElementalIce,     [BattleTargetScope]::EnemySingle, 6,  80, 0.92, [StatId]::Attack,  0, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('mend',         'Mend',         'Restores health to an ally.',             [BattleActionType]::MagicHealing,     [BattleTargetScope]::AllySingle,  8,  48, 1.00, [StatId]::HitPoints, 0, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('greater_heal', 'Revitalize',   'Channel major restorative magic.',        [BattleActionType]::MagicHealing,     [BattleTargetScope]::AllySingle,  4,  95, 1.00, [StatId]::HitPoints, 0, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('war_cry',      'War Cry',      'Temporarily boosts an ally ATK.',         [BattleActionType]::MagicStatAugment, [BattleTargetScope]::AllySingle,  5,  8,  1.00, [StatId]::Attack,  3, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('iron_skin',    'Iron Guard',   'Temporarily boosts an ally DEF.',         [BattleActionType]::MagicStatAugment, [BattleTargetScope]::AllySingle,  5,  8,  1.00, [StatId]::Defense, 3, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('haste',        'Quickstep',    'Temporarily boosts an ally SPD.',         [BattleActionType]::MagicStatAugment, [BattleTargetScope]::AllySingle,  5,  6,  1.00, [StatId]::Speed,   3, [StatusAilment]::None)),
            ([BattleCatalog]::NewActionDef('venom_mist',   'Venom Fang',   'Strikes and inflicts Poison.',            [BattleActionType]::MagicPoison,      [BattleTargetScope]::EnemySingle, 6,  24, 0.88, [StatId]::Attack,  3, [StatusAilment]::Poison)),
            ([BattleCatalog]::NewActionDef('mind_fog',     'Mind Fog',     'Clouds senses and inflicts Confuse.',     [BattleActionType]::MagicConfuse,     [BattleTargetScope]::EnemySingle, 5,  0,  0.82, [StatId]::Attack,  2, [StatusAilment]::Confuse)),
            ([BattleCatalog]::NewActionDef('lullaby',      'Drowsy Song',  'Puts an opponent to Sleep.',              [BattleActionType]::MagicSleep,       [BattleTargetScope]::EnemySingle, 5,  0,  0.82, [StatId]::Attack,  2, [StatusAilment]::Sleep)),
            ([BattleCatalog]::NewActionDef('time_wither',  'Wither Hex',   'Weakens foe ATK and SPD with Aging.',     [BattleActionType]::MagicAging,       [BattleTargetScope]::EnemySingle, 5,  0,  0.85, [StatId]::Attack,  3, [StatusAilment]::Aging))
        )

        Foreach($Def in $Defs) {
            $Catalog[$Def.Id] = $Def
        }

        Return $Catalog
    }

    Static [BattleAction]CreateAction(
        [String]$Id
    ) {
        [Dictionary[String, BattleAction]]$Catalog = [BattleCatalog]::GetActionCatalog()

        If($Catalog.ContainsKey($Id) -EQ $true) {
            Return $Catalog[$Id].Clone()
        }

        Return $null
    }

    Static [BattleEquipment]NewEquipmentDef(
        [String]$Id,
        [String]$Name,
        [String]$Description,
        [EquipmentSlot]$Slot,
        [Hashtable]$StatModifiers,
        [Int]$PurchasePrice,
        [Int]$SellPrice
    ) {
        [BattleEquipment]$Item = [BattleEquipment]::new()
        $Item.Id               = $Id
        $Item.Name             = $Name
        $Item.Description      = $Description
        $Item.Slot             = $Slot
        $Item.StatModifiers    = $StatModifiers
        $Item.PurchasePrice    = $PurchasePrice
        $Item.SellPrice        = $SellPrice

        Return $Item
    }

    Static [Dictionary[String, BattleEquipment]]GetEquipmentCatalog() {
        [Dictionary[String, BattleEquipment]]$Catalog = [Dictionary[String, BattleEquipment]]::new([StringComparer]::OrdinalIgnoreCase)

        [BattleEquipment[]]$Defs = @(
            ([BattleCatalog]::NewEquipmentDef('leather_jerkin',   'Leather Jerkin',   'Supple reinforced leather armor.',       [EquipmentSlot]::Armor,      @{ [StatId]::Defense = 4; [StatId]::MagicDefense = 2; [StatId]::Speed = 1 }, 120, 60)),
            ([BattleCatalog]::NewEquipmentDef('iron_breastplate', 'Iron Cuirass',     'Heavy steel chestplate.',                [EquipmentSlot]::Armor,      @{ [StatId]::Defense = 8; [StatId]::MagicDefense = 3 }, 280, 140)),
            ([BattleCatalog]::NewEquipmentDef('arcane_vestments', 'Runic Mantle',     'Woven robes attuned to magic.',          [EquipmentSlot]::Armor,      @{ [StatId]::Defense = 4; [StatId]::MagicDefense = 8; [StatId]::MagicAttack = 3 }, 300, 150)),
            ([BattleCatalog]::NewEquipmentDef('ruby_ring',        'Ruby Signet',      'Channels offensive strength.',           [EquipmentSlot]::Accessory1, @{ [StatId]::Attack = 5; [StatId]::MagicAttack = 3 }, 200, 100)),
            ([BattleCatalog]::NewEquipmentDef('hawks_eye',        'Hawk Monocle',     'Sharpens aim and awareness.',            [EquipmentSlot]::Accessory1, @{ [StatId]::Accuracy = 6; [StatId]::Luck = 2 }, 190, 95)),
            ([BattleCatalog]::NewEquipmentDef('obsidian_band',    'Vanguard Ring',    'Forged for front-line fighters.',        [EquipmentSlot]::Accessory1, @{ [StatId]::Attack = 6; [StatId]::Defense = 2 }, 240, 120)),
            ([BattleCatalog]::NewEquipmentDef('wind_charm',       'Gale Anklet',      'Lightens steps in battle.',              [EquipmentSlot]::Accessory2, @{ [StatId]::Speed = 5; [StatId]::Accuracy = 2 }, 210, 105)),
            ([BattleCatalog]::NewEquipmentDef('clover_talisman',  'Clover Charm',     'Brings fortune in critical moments.',    [EquipmentSlot]::Accessory2, @{ [StatId]::Luck = 6; [StatId]::Speed = 2 }, 220, 110)),
            ([BattleCatalog]::NewEquipmentDef('aegis_brooch',     'Aegis Brooch',     'Wards against physical and magic blows.',[EquipmentSlot]::Accessory2, @{ [StatId]::Defense = 4; [StatId]::MagicDefense = 4 }, 230, 115))
        )

        Foreach($Def in $Defs) {
            $Catalog[$Def.Id] = $Def
        }

        Return $Catalog
    }

    Static [BattleEquipment]CreateEquipment(
        [String]$Id
    ) {
        [Dictionary[String, BattleEquipment]]$Catalog = [BattleCatalog]::GetEquipmentCatalog()

        If($Catalog.ContainsKey($Id) -EQ $true) {
            Return $Catalog[$Id].Clone()
        }

        Return $null
    }

    Static [Void]PopulateInventoriesForTesting(
        [PlayerEntity]$Hero
    ) {
        [Dictionary[String, BattleAction]]$ActionCatalog = [BattleCatalog]::GetActionCatalog()

        Foreach($Action in $ActionCatalog.Values) {
            $Hero.ActionInventory.Add($Action) | Out-Null
        }

        [Dictionary[String, BattleEquipment]]$EquipCatalog = [BattleCatalog]::GetEquipmentCatalog()

        Foreach($Item in $EquipCatalog.Values) {
            $Hero.ItemInventory.AddEquipment($Item)
        }
    }

    Static [List[PlayerEntity]]CreatePartyPreset(
        [Int]$PartySize
    ) {
        [Int]$SafeSize               = [Math]::Clamp($PartySize, 1, 4)
        [List[PlayerEntity]]$Party   = [List[PlayerEntity]]::new()

        [Hashtable[]]$Templates = @(
            @{
                Id         = 'alis'
                Name       = 'Alis'
                Gen        = [Gender]::Female
                Affinity   = [BattleActionType]::ElementalFire
                Color      = [ColorLibrary]::AppleRedLight
                Stats      = @(180, 60, 22, 14, 20, 12, 14, 10, 18)
                Actions    = @('punch', 'flame_punch', 'fireball', 'mend')
                Equipment  = @('leather_jerkin', 'ruby_ring', 'wind_charm')
            },
            @{
                Id         = 'odin'
                Name       = 'Odin'
                Gen        = [Gender]::Male
                Affinity   = [BattleActionType]::ElementalWind
                Color      = [ColorLibrary]::AppleGreenLight
                Stats      = @(210, 45, 26, 18, 14, 11, 12, 8, 17)
                Actions    = @('kick', 'wind_slash', 'war_cry', 'iron_skin')
                Equipment  = @('iron_breastplate', 'obsidian_band', 'aegis_brooch')
            },
            @{
                Id         = 'myau'
                Name       = 'Myau'
                Gen        = [Gender]::Unisex
                Affinity   = [BattleActionType]::ElementalEarth
                Color      = [ColorLibrary]::AppleYellowLight
                Stats      = @(150, 75, 16, 13, 22, 16, 17, 15, 19)
                Actions    = @('quick_slash', 'rock_throw', 'mend', 'venom_mist')
                Equipment  = @('leather_jerkin', 'hawks_eye', 'clover_talisman')
            },
            @{
                Id         = 'noah'
                Name       = 'Noah'
                Gen        = [Gender]::Male
                Affinity   = [BattleActionType]::ElementalIce
                Color      = [ColorLibrary]::AppleCyanLight
                Stats      = @(145, 95, 13, 11, 28, 18, 13, 12, 18)
                Actions    = @('ice_shard', 'blizzard', 'greater_heal', 'lullaby')
                Equipment  = @('arcane_vestments', 'ruby_ring', 'clover_talisman')
            }
        )

        [ActionSlot[]]$ActionSlots = @([ActionSlot]::A, [ActionSlot]::B, [ActionSlot]::C, [ActionSlot]::D)

        For([Int]$Idx = 0; $Idx -LT $SafeSize; $Idx++) {
            [Hashtable]$Tpl       = $Templates[$Idx]
            [Int[]]$S             = [Int[]]$Tpl['Stats']
            [PlayerEntity]$Hero   = [PlayerEntity]::new()
            $Hero.Id              = $Tpl['Id']
            $Hero.Name            = $Tpl['Name']
            $Hero.Gen             = $Tpl['Gen']
            $Hero.Affinity        = $Tpl['Affinity']
            $Hero.NameColor       = $Tpl['Color']

            $Hero.InitializeDefaultStats($S[0], $S[1], $S[2], $S[3], $S[4], $S[5], $S[6], $S[7], $S[8])
            [BattleCatalog]::PopulateInventoriesForTesting($Hero)

            [String[]]$ActionIds = [String[]]$Tpl['Actions']

            For([Int]$SlotIdx = 0; $SlotIdx -LT 4; $SlotIdx++) {
                [BattleAction]$Act = [BattleCatalog]::CreateAction($ActionIds[$SlotIdx])

                $Hero.EquipAction($ActionSlots[$SlotIdx], $Act) | Out-Null
            }

            [String[]]$GearIds = [String[]]$Tpl['Equipment']

            $Hero.EquipItem([EquipmentSlot]::Armor,      [BattleCatalog]::CreateEquipment($GearIds[0])) | Out-Null
            $Hero.EquipItem([EquipmentSlot]::Accessory1, [BattleCatalog]::CreateEquipment($GearIds[1])) | Out-Null
            $Hero.EquipItem([EquipmentSlot]::Accessory2, [BattleCatalog]::CreateEquipment($GearIds[2])) | Out-Null

            $Party.Add($Hero)
        }

        Return $Party
    }

    Static [String[]]GetEnemySpeciesNames() {
        Return @(
            'Bat',
            'Nightwing',
            'Wingblight',
            'Darkfang',
            'Nocturna',
            'Bloodswoop',
            'Duskbane'
        )
    }

    Static [Hashtable]GetEnemySpeciesTable() {
        Return @{
            'Bat' = @{
                Affinity = [BattleActionType]::ElementalIce
                Color    = [ColorLibrary]::Silver
                Stats    = @(95, 40, 15, 10, 12, 10, 11, 6, 14)
                Actions  = @('bite', 'wing_rake', 'ice_shard', 'lullaby')
                Bag      = @([ActionSlot]::A, [ActionSlot]::A, [ActionSlot]::A, [ActionSlot]::B, [ActionSlot]::B, [ActionSlot]::C, [ActionSlot]::C, [ActionSlot]::D)
                Gold     = 35
                Items    = @('Bat Wing')
            }
            'Nightwing' = @{
                Affinity = [BattleActionType]::ElementalDark
                Color    = [ColorLibrary]::AppleIndigoLight
                Stats    = @(115, 50, 17, 12, 16, 12, 14, 8, 16)
                Actions  = @('bite', 'wing_rake', 'dark_pulse', 'mind_fog')
                Bag      = @([ActionSlot]::A, [ActionSlot]::A, [ActionSlot]::B, [ActionSlot]::B, [ActionSlot]::C, [ActionSlot]::C, [ActionSlot]::C, [ActionSlot]::D)
                Gold     = 50
                Items    = @('Shadow Feather')
            }
            'Wingblight' = @{
                Affinity = [BattleActionType]::ElementalWind
                Color    = [ColorLibrary]::ApplePinkDark
                Stats    = @(110, 50, 16, 11, 17, 13, 16, 9, 16)
                Actions  = @('wing_rake', 'wind_slash', 'venom_mist', 'haste')
                Bag      = @([ActionSlot]::A, [ActionSlot]::A, [ActionSlot]::B, [ActionSlot]::B, [ActionSlot]::B, [ActionSlot]::C, [ActionSlot]::C, [ActionSlot]::D)
                Gold     = 55
                Items    = @('Tattered Wing')
            }
            'Darkfang' = @{
                Affinity = [BattleActionType]::ElementalEarth
                Color    = [ColorLibrary]::AppleBrownLight
                Stats    = @(135, 45, 20, 15, 14, 12, 12, 7, 15)
                Actions  = @('bite', 'rock_throw', 'time_wither', 'iron_skin')
                Bag      = @([ActionSlot]::A, [ActionSlot]::A, [ActionSlot]::A, [ActionSlot]::B, [ActionSlot]::B, [ActionSlot]::C, [ActionSlot]::D)
                Gold     = 65
                Items    = @('Obsidian Fang')
            }
            'Nocturna' = @{
                Affinity = [BattleActionType]::ElementalLight
                Color    = [ColorLibrary]::ApplePurpleLight
                Stats    = @(125, 65, 16, 13, 20, 16, 15, 11, 17)
                Actions  = @('wing_rake', 'holy_bolt', 'lullaby', 'mend')
                Bag      = @([ActionSlot]::A, [ActionSlot]::A, [ActionSlot]::B, [ActionSlot]::B, [ActionSlot]::B, [ActionSlot]::C, [ActionSlot]::D)
                Gold     = 75
                Items    = @('Moonlight Dust')
            }
            'Bloodswoop' = @{
                Affinity = [BattleActionType]::ElementalFire
                Color    = [ColorLibrary]::AppleRedLight
                Stats    = @(130, 60, 21, 12, 19, 13, 15, 10, 17)
                Actions  = @('bite', 'flame_punch', 'fireball', 'war_cry')
                Bag      = @([ActionSlot]::A, [ActionSlot]::A, [ActionSlot]::B, [ActionSlot]::B, [ActionSlot]::C, [ActionSlot]::C, [ActionSlot]::D)
                Gold     = 80
                Items    = @('Ember Claw')
            }
            'Duskbane' = @{
                Affinity = [BattleActionType]::ElementalWater
                Color    = [ColorLibrary]::AppleOrangeLight
                Stats    = @(155, 70, 22, 16, 21, 16, 14, 12, 18)
                Actions  = @('wing_rake', 'aqua_jet', 'tidal_wave', 'venom_mist')
                Bag      = @([ActionSlot]::A, [ActionSlot]::A, [ActionSlot]::B, [ActionSlot]::B, [ActionSlot]::C, [ActionSlot]::C, [ActionSlot]::D)
                Gold     = 100
                Items    = @('Dusk Crest')
            }
        }
    }

    Static [List[EnemyEntity]]CreateEnemySquad(
        [String]$SpeciesName,
        [Int]$Count,
        [ATCoordinates]$ImageOrigin
    ) {
        [Hashtable]$SpeciesTable = [BattleCatalog]::GetEnemySpeciesTable()
        [String]$ResolvedSpecies = ($SpeciesTable.ContainsKey($SpeciesName) -EQ $true) ? $SpeciesName : 'Bat'
        [Hashtable]$Spec         = $SpeciesTable[$ResolvedSpecies]
        [Int]$SafeCount          = [Math]::Clamp($Count, 1, 6)
        [EnemyEntityImage]$Img   = [BattleCatalog]::GetEnemyImage($ResolvedSpecies, $ImageOrigin)
        [List[EnemyEntity]]$Squad = [List[EnemyEntity]]::new()
        [ActionSlot[]]$Slots     = @([ActionSlot]::A, [ActionSlot]::B, [ActionSlot]::C, [ActionSlot]::D)
        [Int[]]$S                = [Int[]]$Spec['Stats']
        [String[]]$ActionIds     = [String[]]$Spec['Actions']

        For([Int]$Idx = 0; $Idx -LT $SafeCount; $Idx++) {
            [EnemyEntity]$Enemy   = [EnemyEntity]::new()
            $Enemy.Id             = "$($ResolvedSpecies.ToLower())_$($Idx + 1)"
            $Enemy.SpeciesName    = $ResolvedSpecies
            $Enemy.SquadIndex     = $Idx
            $Enemy.Name           = ($SafeCount -GT 1) ? "$($ResolvedSpecies) $($Idx + 1)" : $ResolvedSpecies
            $Enemy.Affinity       = $Spec['Affinity']
            $Enemy.NameColor      = $Spec['Color']
            $Enemy.Image          = $Img
            $Enemy.ActionMarbleBag = [ActionSlot[]]$Spec['Bag']
            $Enemy.SpoilsGold     = [Int]$Spec['Gold']

            Foreach($ItemName in $Spec['Items']) {
                $Enemy.SpoilsItems.Add([String]$ItemName)
            }

            $Enemy.InitializeDefaultStats($S[0], $S[1], $S[2], $S[3], $S[4], $S[5], $S[6], $S[7], $S[8])

            For([Int]$SlotIdx = 0; $SlotIdx -LT 4; $SlotIdx++) {
                [BattleAction]$Act = [BattleCatalog]::CreateAction($ActionIds[$SlotIdx])

                $Enemy.EquipAction($Slots[$SlotIdx], $Act) | Out-Null
            }

            $Squad.Add($Enemy)
        }

        Return $Squad
    }
}
