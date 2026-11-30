# Parabolan Dust — Room Connectivity Graph

> Source: [RoomConnectivityGraph.gd](../parabolan-dust/scripts/systems/RoomConnectivityGraph.gd) & [RoomStage3D.gd](../parabolan-dust/scripts/rooms/RoomStage3D.gd)

```mermaid
flowchart LR
  subgraph Themes["Room Themes (Wall + Floor + Lighting)"]
    T_OFF["office (Warm Tungsten)"]
    T_SHP["shop (Amber Pendant)"]
    T_BNK["bunker (Red Hazard)"]
    T_BSD["bsod (CRT Blue #1a55ff)"]
    T_STR["storage (Cool Fluorescent)"]
  end

  subgraph Anchors["Primary Anchor Objects"]
    A_LAP["classic_laptop"]
    A_TV["Television_01"]
    A_REG["CashRegister_01"]
    A_CHST["treasure_chest"]
    A_BRL["Barrel_01"]
    A_TOOL["metal_toolbox"]
    A_MASK["old_gas_mask"]
    A_GREN["stick_grenade"]
    A_EXT["korean_fire_extinguisher_01"]
  end

  T_OFF --> A_LAP & A_TV & A_BRL
  T_SHP --> A_REG & A_CHST
  T_BNK --> A_BRL & A_GREN & A_MASK
  T_BSD --> A_TV & A_LAP
  T_STR --> A_TOOL & A_EXT & A_BRL

  A_LAP --> binder_notebook & desk_lamp_arm_01 & A_TV & korean_public_payphone_01
  A_TV --> A_LAP & vintage_radio_transceiver & security_camera_01 & binder_notebook
  A_REG --> A_CHST & medical_box & russian_food_cans_01 & brass_blowtorch
  A_CHST --> medical_box & brass_blowtorch & crowbar_01 & A_TOOL
  A_BRL --> can_rusted & crowbar_01 & WetFloorSign_01 & A_EXT & A_TOOL
  A_TOOL --> brass_blowtorch & crowbar_01 & can_rusted & WetFloorSign_01
  A_MASK --> medical_box & A_GREN & vintage_radio_transceiver & A_BRL
```
