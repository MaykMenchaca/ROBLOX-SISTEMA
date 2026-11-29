# Registro de decisiones

Aquí anotamos **qué decidimos y por qué**, para no volver a discutir lo mismo y para que quien se una después entienda el proyecto.
Una decisión solo se cambia en la llamada semanal, agregando una entrada nueva que diga qué decisión reemplaza.

Formato: `D-XX · fecha · decisión` + motivo.

---

### D-01 · 2026-11-29 · Género: infección por rondas con agarre y rescate
Basado en "El Zombie", el juego que Mayk inventó en la primaria. Reemplaza la idea inicial de un juego de combate PvP.
**Por qué:** es técnicamente más simple que el combate, apto para todas las edades, combina lo competitivo (humanos contra zombies) con lo cooperativo (rescatarse) y deja muchos momentos para compartir.

### D-02 · 2026-11-29 · Público e idiomas: todas las edades, inglés y español
**Por qué:** es el mayor alcance posible. Implica zombies caricaturescos y "armas" de juguete (sin sangre).

### D-03 · 2026-11-29 · Estilo visual: caricatura / low poly
**Por qué:** es el más fácil de producir para principiantes y el que mejor corre en celulares.

### D-04 · 2026-11-29 · Monetización sin pay to win
Las habilidades se ganan jugando; con dinero real solo se venden cosméticos, VIP, x2 monedas y servidores privados. Las cajas con rareza quedan pendientes de la investigación (políticas de Roblox).

### D-05 · 2026-11-29 · Alcance del MVP y fecha
MVP en ≈ 6 meses (junio 2027): modo Infección, 1 mapa, 2 habilidades por bando, monedas, guardado, tienda de 6–10 skins, móvil, bilingüe. Estampida solo si da tiempo.

### D-06 · 2026-11-29 · Flujo de trabajo
GitHub Flow (ramas + PR con revisión), Conventional Commits, CHANGELOG por fase, código con Rojo y mapas con Team Create. Claude Code con plugins compartidos (Superpowers, roblox-dev, code-review) y skills de diseño de roblox-brain.

---

## Pendientes de decidir
- [ ] Nombre definitivo del juego (ideas: *El Zombie*, *Recreo Zombie / Zombie Recess*).
- [ ] Duración del agarre y cuánto ayuda forcejear. *Investigación: 3 s, con un toque válido cada 0.2–0.25 s.*
- [ ] ¿Los zombies convertidos son más lentos que el Paciente Cero?
- [ ] ¿Pistola de agua, empujador inflable o ambos?
- [ ] ¿Estampida entra al MVP? *Investigación: el cuaderno recomienda lanzar con 1 mapa clásico + 1 mapa de Estampida.*
- [ ] ¿Cajas con rareza o solo compra directa? *Investigación: sin cajas pagadas en el MVP; si algún día las hay, probabilidades exactas visibles y PolicyService.*
- [ ] ¿Vender monedas por Robux? *Ojo: si se venden, ninguna caja puede usar esas monedas sin cumplir las reglas de artículos aleatorios pagados. Elegir una vía.*
- [ ] Inmunidad después del rescate: ¿1.5 s o 2 s?
- [ ] Zombies iniciales por número de jugadores. *Investigación (propuesta): 1 hasta 14, 2 desde 15, máximo 3 con más de 20.*

> Las recomendaciones en cursiva vienen de [la investigación](investigacion/) y son puntos de partida: se confirman en los playtests.
