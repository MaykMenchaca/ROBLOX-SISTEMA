# Concepto del juego — "Atrapa al Humano"

> Antes se llamaba "El Zombie" ([D-23](DECISIONES.md)).

> Versión 0, borrador. Se basa en el juego que inventaste en la primaria y se irá ajustando con lo que digan los cuadernos de NotebookLM y las pruebas con jugadores.

## La idea en una frase

**Un juego de persecución por rondas, como los del recreo: un zombie empieza persiguiendo a todos y cada persona que atrapa se vuelve zombie. Pero mientras te tiene agarrado, otro jugador puede llegar a rescatarte.**

## ¿Qué género es?

No es un shooter ni un juego de combate. Es un juego de **infección o "tag" asimétrico**, de la familia de "las traes", donde pocos persiguen a muchos. Esto le conviene mucho al proyecto:

| Aspecto | Combate PvP | Infección con rescate ("Atrapa al Humano") |
|---|---|---|
| Dificultad técnica | Alta (golpes, proyectiles, latencia) | **Baja a media** (toques, estados, velocidad) |
| Apto para todas las edades | Hay que cuidar la violencia | **Sí, de forma natural** |
| Competitivo y cooperativo | Hay que diseñar dos modos | **Ya viene incluido**: humanos contra zombies, y los humanos cooperan entre sí al rescatarse |
| Momentos para TikTok | Depende de la habilidad | **Muchos**: rescates en el último segundo, estampidas, "el último sobreviviente" |
| Aprenderlo en 10 segundos | Difícil | **Inmediato**: todos jugamos algo así de niños |

Los juegos de persecución e infección ya son un género conocido en Roblox. Lo que nos diferencia es **el agarre con rescate** y **el modo Estampida**.

---

## Mecánica principal: agarre y rescate

Así funciona lo que jugaban en la primaria, llevado a Roblox:

1. **El zombie se acerca a un humano y pulsa AGARRAR.** No se convierte al instante: ambos se quedan inmóviles y aparece una barra de "conversión" de unos **3 segundos**.
2. **El humano atrapado forcejea.** Toca un botón grande (en el celular) o una tecla repetidamente, y cada toque hace retroceder un poco la barra. Solo no alcanza para soltarse, pero gana tiempo.
3. **Otro humano puede rescatarlo.** Si llega cerca y presiona **"Rescatar"** antes de que la barra se llene:
   - El zombie queda **aturdido 2 segundos**.
   - Los dos humanos reciben un **impulso de velocidad** para escapar.
   - El que rescató gana monedas extra y suma un **"rescate"** a su marcador.
   - El rescatado tiene **2 segundos de inmunidad** para que no lo vuelvan a agarrar enseguida.
4. **Si la barra se llena, el humano se vuelve zombie** y empieza a perseguir a los demás.

**Por qué funciona:** mientras agarra a alguien, el zombie **no puede perseguir a nadie más**. Eso crea decisiones en cada momento. ¿Arriesgo mi vida para rescatar a mi amigo? ¿El zombie está usando al atrapado de carnada? De ahí salen los mejores clips.

## Modos de juego

### Modo 1: Infección (principal)
- **Rondas de unos 3 minutos.** Hay un lobby, una votación de mapa y luego la ronda.
- Al inicio, **1 zombie** ("Paciente Cero"), o más con servidores grandes: 2 desde 15 jugadores y máximo 3 con más de 20 (D-09). Los humanos tienen **10 segundos de ventaja** para dispersarse.
- **Ganan los humanos** si al menos uno sobrevive al tiempo. **Ganan los zombies** si convierten a todos.
- Al final aparece una **pantalla de premios**: Héroe de la ronda (más rescates), Mejor zombie (más conversiones) y Último sobreviviente.

### Modo 2: Estampida (lo del patio de atrás)
- Hay **dos zonas seguras**, una en cada extremo del mapa, y los zombies se quedan **en una franja en medio**.
- Al sonar el silbato, **todos los humanos tienen que cruzar** al otro lado en pocos segundos. Quien no cruce a tiempo se convierte automáticamente, para obligar a moverse.
- Los atrapados se vuelven zombies y se unen al centro. Cada cruce es más difícil.
- **Gana el último humano en pie.** Son rondas cortas (unos 2 minutos), muy caóticas y muy compartibles.

### Ideas para después del lanzamiento
- **Modo noche:** el mapa está oscuro y los humanos llevan linterna.
- **Zombie jefe:** un zombie gigante en eventos especiales.
- **Eventos de temporada:** Día de Muertos, Navidad, regreso a clases.

---

## Habilidades (aptitudes)

Cada jugador lleva **1 habilidad activa por bando**, con tiempo de recarga. Se desbloquean **jugando, con monedas**. **Ninguna habilidad se vende con dinero real**, para que el juego no sea pay to win.

| Humanos | Efecto |
|---|---|
| **Pistola de agua / empujador inflable** | Empuja al zombie hacia atrás y lo frena 1 s (es tu idea de "armas para empujarlo") |
| **Cáscara de plátano** | Deja una trampa: el zombie que la pisa se resbala |
| **Bomba de humo** | Te vuelve difícil de ver durante unos segundos |

Correr con energía es un control de todos (D-20), no una habilidad.

| Zombies | Efecto |
|---|---|
| **Salto** | Se lanza hacia adelante para alcanzar a alguien |
| **Rugido** | Deja sin energía para correr a los humanos cercanos durante 3 s |
| **Olfato** | Ve al humano más cercano a través de las paredes durante 3 s |
| **Trepar** | Sube muros bajos por un momento |

Las "armas" son **juguetes**: pistolas de agua, martillos inflables o fideos de alberca. Empujan y frenan, pero no hacen daño. Así el juego sigue siendo apto para todas las edades y no se vuelve un shooter.

## Skins y personalización

Aquí hay un detalle clave: **casi todos terminan siendo zombies en algún momento**, así que las **skins de zombie se ven muchísimo**. Por eso son tan importantes como las de humano.

- **Skins de humano:** uniformes escolares, disfraces, ropa de temporada.
- **Skins de zombie:** zombie payaso, zombie astronauta, zombie luchador, zombie calaverita.
- **Efectos de agarre y conversión:** lo que pasa cuando conviertes a alguien (confeti verde, rayos, etc.).
- **Efectos de rescate:** la animación al salvar a alguien.
- **Skins de herramientas:** colores y formas de la pistola de agua o del empujador.
- **Emotes:** bailes de victoria y burlas sanas.
- **Mascotas:** solo cosméticas; te acompañan, pero no dan ventaja.

## Progresión y monedas

- **Se ganan monedas** por sobrevivir (cada 10 s), por rescatar, por convertir a alguien y por ganar la ronda.
- **Los niveles (XP)** desbloquean habilidades y algunas skins.
- **Recompensa diaria** y **rachas** para que los jugadores regresen.

## Monetización (borrador, a validar con el cuaderno)

| Producto | Tipo | Nota |
|---|---|---|
| **Servidores privados** | Función de Roblox | Ideal para jugar con los amigos de la escuela, como en el recreo |
| **VIP** | Game Pass | Etiqueta en el chat, bono de monedas, acceso a un emote exclusivo |
| **x2 monedas** | Game Pass | Acelera la progresión, pero no da poder directo |
| **Paquetes de skins** | Developer Product | Solo cosméticos |
| **Cajas de skins con rareza** | Por decidir | Depende de lo que permiten las políticas de Roblox (V-24) |

## Mapas

Estilo **caricatura / low poly**, de tamaño mediano y con rutas de escape en forma de circuito (para que los humanos puedan correr en círculos, como en el patio).

1. **El patio de la escuela.** Fue el primer mapa, el de la historia original. Está guardado: lo sustituyó Ciudad invadida.
2. **El mercado:** puestos, pasillos estrechos y lonas.
3. **El parque:** juegos infantiles, árboles y una fuente.
4. **El panteón en Día de Muertos:** con un toque cultural y sin dar miedo excesivo.

## Por qué podría hacerse viral

- **Nostalgia:** "el juego del recreo", fácil de explicar en un video de TikTok de 10 segundos.
- **Clips naturales:** rescates en el último segundo, la estampida, el último sobreviviente contra 15 zombies.
- **Se juega en grupo:** los servidores privados y la invitación a amigos traen jugadores nuevos.
- **Pantalla de premios:** "Héroe de la ronda" es un logro que la gente captura y presume.

## Alcance del MVP (6 meses, menos de 5 h por semana por persona)

**Entra en el MVP:**
- Modo Infección con agarre, forcejeo y rescate.
- 3 mapas grandes e interactivos: Ciudad invadida, que sustituye al patio de la escuela, y Planeta Esmeralda (Infección), y Dentro del arcade (Estampida) ([D-22](DECISIONES.md), [D-27](DECISIONES.md)). El [Pueblo de la Niebla](mapas/pueblo.md), el [Hospital en Cuarentena](mapas/hospital.md) y el [Salón Gigante](mapas/salon.md) ya están hechos aparte; falta decidir si entran al lanzamiento.
- Zombies coleccionables: atrapas o rescatas humanos del mapa y ganas un zombie que se queda contigo ([D-24](DECISIONES.md)).
- Un evento grande por mapa ([D-25](DECISIONES.md)) y el lobby nuevo "La Plaza" con votación de mapa ([D-27](DECISIONES.md)).
- 2 habilidades por bando.
- Monedas, guardado de datos y una tienda con 6 a 10 skins.
- Controles e interfaz para celular.
- Inglés y español.

**Si da tiempo:** el modo Estampida (es sencillo y podría entrar).

**Después del lanzamiento:** más mapas, mascotas, eventos, modo noche y zombie jefe.

### Plan tentativo por mes

*(Es el plan original. El vigente está en [PLAN.md](PLAN.md).)*

| Mes | Meta |
|---|---|
| 1 | Cuentas, Roblox Studio y entorno de trabajo. **Prototipo gris**: tocar = zombie, con rondas que empiezan y terminan |
| 2 | **Agarre, forcejeo y rescate** funcionando; controles en celular |
| 3 | **Mapa del patio** en low poly, sonidos y efectos básicos |
| 4 | **Monedas, guardado y tienda** con las primeras skins, y 2 habilidades por bando |
| 5 | Modo Estampida (si da tiempo), traducción y **pruebas con amigos** |
| 6 | Ícono, miniaturas, cuentas de TikTok y **lanzamiento beta** |

---

## Decisiones abiertas

- [x] Nombre del juego: *Atrapa al Humano* ([D-23](DECISIONES.md)).
- [ ] Duración del agarre (¿3 s?) y cuánto ayuda forcejear.
- [ ] ¿Los zombies convertidos son más lentos que el Paciente Cero?
- [ ] ¿Pistola de agua, empujador inflable o ambos?
- [ ] ¿El modo Estampida entra en el MVP o después?
- [ ] ¿Cajas con rareza o solo compra directa? (lo decide la investigación)
