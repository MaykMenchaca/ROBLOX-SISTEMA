# Mapa "Dentro del arcade" (Estampida)

Pista larga dentro de una máquina de videojuegos: de noche, con neón. Los humanos la cruzan de punta a punta mientras los zombies los esperan en medio. Decisión: [D-22](../DECISIONES.md).

- **Versión:** `arcade-1`, 509 piezas. Constructor: [construir-mapas-extra.luau](../../scripts/map/construir-mapas-extra.luau).
- **Tamaño:** 360 studs de zona a zona, 70 de ancho. Zona azul al oeste y zona naranja al este.
- **Funciona en los dos sentidos:** los cruces van de ida y de vuelta.

## Tramos (X desde el centro)

| De | A | Qué hay | Cómo se pasa |
|---|---|---|---|
| −180 | −150 | Maquinitas | Sirven para taparse |
| −150 | −90 | 5 barras que giran | Se saltan o se rodean; si te pegan, te empujan |
| −70 | −10 | Hoyo con 3 caminos | Puente seguro (norte), pisos que se apagan (centro), botones para saltar (sur) |
| −10 | 10 | Isla con una palanca gigante | Descanso y power-ups |
| 10 | 70 | El mismo hoyo, al revés | El puente seguro queda al sur |
| 90 | 150 | 4 bloques con ojos que van y vienen | Se espera el hueco |
| 150 | 180 | Maquinitas | Sirven para taparse |

Los pisos que se apagan parpadean en blanco 0.9 s antes. **Caer a un hoyo no convierte a nadie:** regresas al último piso firme, y solo pierdes tiempo.

## Reglas de los cruces (propuesta hasta el playtest)

4 cruces de 38, 35, 32 y 29 segundos, y 6 monedas por cruce (en total, lo mismo que 8 cruces de 3). Medido en Studio con un robot que casi no esquivaba: 29 a 36 s caminando y 20 s a 22 studs/s.

## Qué revisar jugando

- ¿Alcanza el tiempo en teléfono, sobre todo en el último cruce?
- ¿Los zombies se amontonan en el puente seguro?
- ¿Los golpes se sienten justos o desesperan?
