-- juego a dos con capturas seguidas
function main()
  RND=tonumber(os.getenv('SEED') or '5') start(tonumber(os.getenv('STG') or '0'),true) RND=tonumber(os.getenv('SEED') or '5')
  bot(1) bot(2) hooks[#hooks+1]=function() if frame%200<140 then w8(0x3614,35) w8(0x3615,35) end end
  F(tonumber(os.getenv('T0') or '100')) for i=1,tonumber(os.getenv('NS') or '12') do F(tonumber(os.getenv('DT') or '60')) snap() end
end
