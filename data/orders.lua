-- The Guard's Orders. Generated: don't edit it by hand.
return {
  reach = 250,
  reach_with_vox = 500,
  seconds = 10,
  cooldown = 20,
  orders = {
    move_move_move = {
      id = "move_move_move", nr = 1, name = "Move! Move! Move!", by = "platoon_commander",
      text = "Everyone runs 35% faster and can't be pinned.", sign = "Dust at the boots, whistle",
    },
    take_cover = {
      id = "take_cover", nr = 2, name = "Take Cover!", by = "platoon_commander",
      text = "Everyone who's standing still takes 30% less damage.", sign = "Soldiers drop to a crouch pose",
    },
    take_aim = {
      id = "take_aim", nr = 3, name = "Take Aim!", by = "sergeant",
      text = "Everyone in his section who's standing still is a quarter more accurate. You see them all raise their rifles at the same moment.",
      sign = "Rifles come up together",
    },
    first_rank = {
      id = "first_rank", nr = 4, name = "First Rank, Fire! Second Rank, Fire!", by = "platoon_commander",
      text = "Everyone with a lasgun who has an enemy in sight and in range fires at the same moment, and again a second later.",
      sign = "The whole line flashes",
    },
    fix_bayonets = {
      id = "fix_bayonets", nr = 5, name = "Fix Bayonets!", by = "commissar",
      text = "Everyone does half again as much damage in close combat, and charges the nearest enemy within 150 pixels.",
      sign = "Voice line",
    },
    duty_and_honour = {
      id = "duty_and_honour", nr = 6, name = "Duty and Honour!", by = "commissar",
      text = "Nobody runs away, and the enemy can't capture any ground these soldiers are standing on.",
      sign = "Voice line",
    },
  },
}
