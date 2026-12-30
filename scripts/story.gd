extends RefCounted
## Guion del Acto I y archivo histórico. La ficción usa nombres inventados; MEMORIA contiene hechos reales con su fuente.
const INTRO := ["Alto Quimbayo, 2004. Una provincia que no sale en las noticias.", "Aquí se cruzan una guerrilla que lleva cuarenta años en el monte, unas autodefensas pagadas por hacendados y el dinero de la coca.", "En medio está la gente. Siempre está la gente.", "Llega una compañía nueva. Cuatro soldados en una finca cafetera, antes del amanecer."]
const BRIEF := {
	"esperanza": [["asalto", "Dos civiles retenidos en la casa: doña Rosalba, dueña de la finca, y el profesor Anselmo."], ["tirador", "Los cuida el Frente Quebracho. Los manda un tal Tizón."], ["asalto", "No saben que estamos aquí. Entramos, sacamos a los dos y nadie se hace el héroe."]],
	"escuela": [["civil0", "Sargento, los niños llevan dos semanas sin clase. El camino a la escuela está minado."], ["explosivos", "A mi hermano lo mató una así, de tarro y jeringa. Yo las saco."], ["asalto", "Cuatro minas marcadas y puede haber más. Tenemos hasta el mediodía."]],
	"mercado": [["civil0", "Bajaron unos hombres con brazalete blanco. Traen una lista. Mi nombre está de primero."], ["enfermera", "Autodefensas. Vienen por la gente de la lista, no por nosotros."], ["asalto", "Pues tendrán que pasar por esta plaza. Vigilen las cuatro calles."]],
	"cocina": [["tirador", "Huele a gasolina desde el río. Es una cocina de La Mapaná."], ["explosivos", "De aquí sale la plata de todos: la del Quebracho y la de los del brazalete."], ["asalto", "Tres estaciones. En cuanto caiga la primera van a venir. Entren, inutilicen y salgan."]],
	"paramo": [["asalto", "El que lleva las cuentas de las Autodefensas sube hoy al páramo con sus libros."], ["enfermera", "¿Y si en esos libros aparece alguien nuestro?"], ["asalto", "Entonces lo necesitamos vivo, con más razón."]],
	"adentro": [["civil1", "Me llamo Hermides Toro. Llevo diecinueve años en el Quebracho. No quiero cumplir veinte."], ["civil0", "Yo respondo por ellos. Si caminan solos hasta el helicóptero, no llegan."], ["asalto", "Los del brazalete los esperan en el cañón. Hoy la misión es que tres personas lleguen caminando."]]}
const OUTRO := {
	"esperanza": [["civil0", "Me quemaron el beneficiadero, sargento. Pero aquí estoy. ¿Quién les dijo que estábamos aquí?"], ["asalto", "Esa pregunta me la estoy haciendo yo también."]],
	"escuela": [["civil1", "Hoy vinieron diecinueve. Mañana vendrán todos."], ["explosivos", "Dígales que sigan por el camino, profe. Todavía no por el potrero."]],
	"mercado": [["civil0", "Amanecimos. Eso ya es mucho decir."], ["tirador", "Mi sargento, uno de ellos tenía un radio de los nuestros. Con nuestra frecuencia."]],
	"cocina": [["explosivos", "Encontré facturas. Combustible comprado con sello de la brigada."], ["asalto", "Guárdelas. No se lo mencione a nadie por radio."]],
	"paramo": [["contador", "Yo solo sumo, señora. Pregúntele al coronel Arango quién resta."], ["asalto", "Eso mismo voy a hacer."]],
	"adentro": [["civil1", "Entregué el fusil y no supe qué hacer con las manos."], ["enfermera", "Eso se aprende. Venga, siéntese."]]}
const RADIO := {
	"esperanza": [["explosivos", "Ojo donde pisan. Si me mantienen cerca, les marco las minas."], ["enfermera", "Si están heridos o rodeados, denles la opción de entregarse."]],
	"escuela": [["explosivos", "Las rojas son las que marcó la comunidad. A mí me toma una acción; a ustedes, dos."]],
	"mercado": [["tirador", "Primer grupo por el occidente. Los demás van a venir por otras calles."]],
	"cocina": [["tirador", "Con esta lluvia no nos oyen. Aprovechen mientras no nos vean."]],
	"paramo": [["tirador", "No se ve a más de nueve casillas. Ellos tampoco nos ven."], ["asalto", "El contador no está armado. Acérquense y pídanle que se entregue."]],
	"adentro": [["asalto", "Nosotros adelante, ellos detrás. Nadie corre solo."]]}
## Decisiones tras cada misión (índice de misión -> decisión)
const CHOICES := {
	0: {"who": "Coronel Arango, por radio", "txt": "Buen trabajo, Rojas. Mande a los suyos a la base. La finca no es asunto del Ejército.", "opts": [
		{"t": "Quedarse un día a reparar la finca", "note": "-15 suministros, +10 legitimidad", "sup": -15, "legit": 10}, {"t": "Volver a la base con lo recuperado", "note": "+15 suministros, -5 legitimidad", "sup": 15, "legit": -5}]},
	2: {"who": "Coronel Arango, en su despacho", "txt": "Dos muchachos aparecieron muertos en la salida del pueblo. Repórtelos como dados de baja en combate. La brigada necesita resultados este mes.", "opts": [
		{"t": "Negarse y dejar constancia por escrito", "note": "-20 suministros, +15 legitimidad", "sup": -20, "legit": 15, "flag": "constancia"}, {"t": "Firmar el informe", "note": "+40 suministros, -30 legitimidad. Las familias los están buscando.", "sup": 40, "legit": -30, "flag": "firmo"}]},
	4: {"who": "Cabo Luz Mosquera", "txt": "Los libros del contador tienen la firma de Arango en cada pago. ¿Qué hacemos con ellos?", "opts": [
		{"t": "Entregarlos a la Fiscalía y a la prensa", "note": "-10 suministros, +15 legitimidad", "sup": -10, "legit": 15, "flag": "denuncia"}, {"t": "Negociarlos con Arango a cambio de apoyo", "note": "+45 suministros, -20 legitimidad", "sup": 45, "legit": -20, "flag": "trato"}]}}
static func choice(d: Dictionary) -> Dictionary:
	var c: Dictionary = CHOICES[d.choice].duplicate(true)
	if d.choice == 4 and not d.flags.has("libros"): c.txt = "El contador no puede hablar, pero en su maleta hay recibos con la firma de Arango. ¿Qué hacemos con ellos?"
	return c

static func _t(s: String) -> String: return TranslationServer.translate(s)
static func ending(d: Dictionary) -> Array:
	var out := []; var f: Dictionary = d.flags
	if f.has("denuncia"): out.append("Los libros llegaron a un juez y a dos periódicos el mismo día. El coronel Arango pidió la baja antes de que lo llamaran a declarar.")
	else: out.append("El coronel Arango guardó los libros en su caja fuerte y ascendió a fin de año. Usted sabe lo que dicen.")
	if f.has("firmo"): out.append("Las madres de los dos muchachos recorrieron los batallones con sus fotos. La enfermera Mosquera les contó la verdad. Su firma está en el expediente.")
	elif f.has("constancia"): out.append("Los dos muchachos fueron enterrados con su nombre. La constancia que usted escribió es la primera hoja del expediente.")
	out.append(_t("Hermides y los suyos dejaron las armas en la escuela de El Yarumo.") + (" " + _t("Desde la cárcel, Tizón pidió a su gente que hiciera lo mismo.") if f.has("tizon") else ""))
	if d.legit >= 70: out.append("En la vereda ya no apagan la luz cuando pasa la patrulla. Alguien dejó café en la puerta de la base.")
	elif d.legit < 30: out.append("El mapa dice que Alto Quimbayo está bajo control. En los pueblos, las puertas se cierran cuando ustedes llegan.")
	else: out.append("La gente todavía mira de lejos. Pero mira.")
	if d.lost.size(): out.append(_t("No volvieron: %s.") % ", ".join(d.lost.map(_t)))
	return out
static func ending_name(d: Dictionary) -> String:
	if d.legit < 30: return "Tierra arrasada"
	if d.flags.has("denuncia") and d.legit >= 60: return "Palabra cumplida"
	return "Una calma prestada"

## [título, texto, fuente]
const MEMORIA := [
	["Esto es ficción. El país, no", "Alto Quimbayo, sus facciones y sus personajes son inventados. Los hechos de este archivo ocurrieron. El conflicto armado colombiano dejó millones de víctimas y la mayoría no empuñaba un arma.", ""],
	["La Violencia, 1946-1958", "Liberales y conservadores se enfrentaron en una guerra no declarada, agravada por el asesinato de Jorge Eliécer Gaitán en 1948. Se calcula que murieron entre 150.000 y 200.000 personas.", "CIDOB, «Conflicto en Colombia: antecedentes históricos y actores»"],
	["El Frente Nacional y las guerrillas", "En 1958 los dos partidos acordaron turnarse el poder. El pacto redujo la violencia entre ellos, pero dejó por fuera a otras fuerzas. En los años sesenta surgieron las guerrillas; las FARC fechan su origen el 27 de mayo de 1964.", "CIDOB"],
	["Minas antipersonal", "Entre 1990 y febrero de 2026 hubo 12.673 víctimas de minas y munición sin explotar en Colombia. Una de cada cinco murió. Antioquia es el departamento más afectado.", "Acción Integral contra Minas Antipersonal, vía Radio Nacional"],
	["Las autodefensas", "Grupos paramilitares se expandieron por el país en alianza con distintos poderes locales. Las AUC se desmovilizaron entre 2003 y 2006, bajo un proceso ligado a la Ley de Justicia y Paz de 2005. Algunos de sus miembros se rearmaron.", "Centro Nacional de Memoria Histórica"],
	["Quién mató a quién", "La Comisión de la Verdad documentó 450.664 homicidios entre 1985 y 2018. Atribuyó el 45 % a los paramilitares, el 27 % a las guerrillas y el 12 % a agentes del Estado. Según el Centro Nacional de Memoria Histórica, cerca del 80 % de los muertos eran civiles.", "Comisión de la Verdad, Informe final, 2022"],
	["Desaparecer, retener, huir", "El mismo informe registra 121.768 personas desaparecidas, 50.770 secuestradas y más de 7,7 millones desplazadas de su tierra.", "Comisión de la Verdad, Informe final, 2022"],
	["Los «falsos positivos»", "Militares asesinaron a civiles y los presentaron como guerrilleros muertos en combate. En 2021 la JEP estimó al menos 6.402 víctimas entre 2002 y 2008; en 2026 elevó su registro a 7.961 casos entre 1990 y 2016. Señaló que las bajas se exaltaban como medida del éxito.", "Jurisdicción Especial para la Paz, Caso 03"],
	["Dejar las armas", "El 27 de junio de 2017, en Mesetas, Meta, terminó la dejación de armas individuales de las FARC ante la ONU. La Misión acopió 8.994 armas en total. Miles de personas empezaron una vida civil.", "Cancillería de Colombia; El Espectador"]]
static func unlocked(d: Dictionary) -> int: return clampi(2 + d.get("mission", 0) + (2 if d.get("done", false) else 0), 2, MEMORIA.size())
