class_name Cutscenes
extends RefCounted
## Roteiro das cutscenes (estilo Undertale). Cada cutscene = lista de QUADROS; cada quadro = uma imagem + falas.
## Para mudar um texto ou trocar uma imagem, edite aqui. Pontuação ".,!?" faz uma pausinha na digitação.

## Cutscenes que só tocam UMA vez (a primeira). As demais tocam sempre que forem chamadas.
const ONCE: Array[StringName] = [&"ativistas"]

const SCENES := {
	&"ativistas": [
		{
			"image": "res://assets/cutscenes/cutscene_ativistas.png",
			"lines": [
				"Ao se aproximar de Mercúrio, o radar acusa dezenas de naves.",
				"Não são piratas. Não são soldados.",
				"São ativistas. O símbolo da natureza brilha em seus cascos.",
				"Eles lutam para que mais planetas não sejam drenados pela raça humana.",
				"Eles não vão deixar a expedição passar. Defenda a nave!",
			],
		},
	],
	&"mercurio": [
		{
			"image": "res://assets/cutscenes/cutscene_mercurio.png",
			"lines": [
				"Mercúrio. Sem atmosfera, é um deserto mudo de rocha e crateras.",
				"De dia, quatrocentos graus. À noite, menos cento e oitenta.",
				"O Sol gigante arranca átomos da própria superfície. Só o traje de cerâmica e ouro protege.",
				"Gelo nas crateras, metais e silício: tudo o que a Terra veio buscar.",
				"Mas, mesmo aqui, este mundo parece ter dono.",
				"Poder adquirido: CANHÃO DE ENERGIA (tecla C). Um disparo de plasma extremamente potente.",
			],
		},
	],
	&"intro": [
		{
			"image": "res://assets/cutscenes/cutscene_1.png",
			"lines": [
				"Após séculos de exploração, a Terra chegou ao seu limite.",
				"Os humanos criaram as tecnologias mais avançadas de sua história...",
				"mas restou um planeta seco, infértil e quase sem água, o recurso que um dia foi sua maior abundância.",
				"Antes de partir em busca de um novo mundo habitável, restava uma última tentativa.",
			],
		},
		{
			"image": "res://assets/cutscenes/cutscene_2.png",
			"lines": [
				"Governantes de diversos países se uniram em uma única missão.",
				"Coletar recursos em outros planetas do Sistema Solar e, com eles, reviver o nosso lar.",
				"A Expedição RE:SOURCE partirá em busca das Energias Matrizes de Mercúrio, Vênus e Marte.",
				"A Terra tem uma última chance. E ela está nas mãos de vocês.",
			],
		},
		{
			"image": "res://assets/cutscenes/cutscene_3.png",
			"lines": [
				"Você é um dos astronautas da frota interestelar.",
				"A rota parte do primeiro planeta, onde instalações humanas já começaram a ser erguidas...",
				"e segue até o último, jamais explorado pela humanidade.",
				"No caminho, destroços e perigos cruzarão a rota. Boa viagem, astronauta.",
			],
		},
	],
	&"venus": [
		{
			"image": "res://assets/cutscenes/cutscene_venus.png",
			"lines": [
				"Vênus à vista. Uma esfera alaranjada, escondida sob nuvens de ácido.",
				"Quatrocentos e sessenta graus. Pressão esmagadora. Ventos de trezentos por hora.",
				"O traje aguenta, mas não perdoa erros.",
				"E, lá embaixo, algo vive aqui. Algo que não parece feliz em nos ver chegar.",
				"Poder adquirido: ESCUDO DE PLASMA (tecla F). Bloqueia ataques e, no momento exato, reflete dano.",
			],
		},
	],
	&"marte": [
		{
			"image": "res://assets/cutscenes/cutscene_marte.png",
			"lines": [
				"Marte. Nenhum ser humano jamais pisou aqui.",
				"Cada planeta guardava algo precioso... e alguém para protegê-lo.",
				"Talvez a pergunta já não seja o que a Terra precisa levar.",
				"Mas o que ela está disposta a tirar dos outros. Pouse, astronauta.",
				"Poder adquirido: PULSO ELETROMAGNÉTICO (tecla Q). Atordoa os inimigos ao redor.",
			],
		},
	],
}


static func get_scene(id: StringName) -> Array:
	return SCENES.get(id, [])
