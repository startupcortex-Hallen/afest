# Barreiras 360? ? dados reais e fontes

M?dulo implementado em 23/12/2026. A base inicial foi pesquisada em fontes p?blicas em 22/12/2026 e est? persistida no Supabase (`chdzcsrwwzmmvuujbnkk`).

## Resumo
- 45 estabelecimentos reais cadastrados, cada um vinculado a uma conta operacional pr?pria (`estabelecimento.<slug>@afest.app`).
- 34 estabelecimentos com coordenadas reais (OpenStreetMap ou geocodifica??o Nominatim a partir do endere?o p?blico).
- 45 registros de fonte/verifica??o (`estabelecimento_fontes`), 7 hor?rios semanais confirmados (Subway, OpenStreetMap), 14 links sociais/sites e 1 foto p?blica (Real Saloon Casa de Shows).
- 2 eventos oficiais verificados da Prefeitura de Barreiras: R?veillon 2027 (31/12/2026, Pra?a Landulfo Alves) e Barreiras Folia 2027 ? Carnaval Cultural (5 a 9/02/2027, Circuito Z? de Hermes).
- Campos sem confirma??o p?blica permanecem nulos/"N?o informado": hor?rios da maioria dos locais, faixa de pre?o, avalia??es, algumas coordenadas e valores de ingresso.

## Fontes p?blicas utilizadas
- Turismo de Barreiras (Prefeitura, estabelecimentos CADASTUR): https://turismo.barreiras.ba.gov.br/onde-ficar-e-comer/bares-restaurantes-e-lanchonete/
- Prefeitura de Barreiras (eventos oficiais): https://barreiras.ba.gov.br/
- OpenStreetMap / Nominatim (POIs e coordenadas): https://www.openstreetmap.org/
- Encontra Barreiras: https://www.encontrabarreiras.com.br/empresas/real-saloon-casa-de-shows/
- Guia Barreiras: https://barreiras.net.br/casas-de-shows-em-barreiras-ba e https://barreiras.net.br/chopperias-em-barreiras-ba
- Click&Disk Barreiras: https://www.clickdisk.com.br/barreiras-ba/festas

## Estabelecimentos cadastrados

| Nome | Categoria | Endere?o | Fonte | Status |
|---|---|---|---|---|
| Alex Bar e Restaurante | Restaurante | BR 020, Morada Nobre | Turismo de Barreiras (CADASTUR) | verificado |
| Bar e Restaurante do Cabeludo | Bar e Pub | Santa Helena, São Sebastião | Turismo de Barreiras (CADASTUR) | verificado |
| Bar e Restaurante do Val | Bar e Pub | Rua Ipiranga, 231, Vila Regina | Turismo de Barreiras (CADASTUR) | verificado |
| Bendita Chapa | Hamburgueria | Rua São Diogo, 281, Novo Horizonte | Turismo de Barreiras (CADASTUR) | verificado |
| Boteco do Bira | Bar e Pub | Av. José Bonifácio, 575, Centro | Turismo de Barreiras (CADASTUR) | verificado |
| Casa do Rio Restaurante | Restaurante | BR 020/242, Km 607, Chácara Candeias | Turismo de Barreiras (CADASTUR) | verificado |
| Churrascaria Los Pampas | Restaurante | Av. Luís Eduardo Magalhães, 131, Serra do Mimo | Turismo de Barreiras (CADASTUR) | verificado |
| JC Bar e Restaurante | Bar e Pub | Rua Professora Guiomar Porto, 377, Centro | Turismo de Barreiras (CADASTUR) | verificado |
| Josy Marmitaria e Hamburgueria | Hamburgueria | Av. Maia, 171, São Pedro | Turismo de Barreiras (CADASTUR) | verificado |
| O Barrigudo Bar e Restaurante | Bar e Pub | Rua Pedro Rêgo, 10, Jardim Ouro Branco | Turismo de Barreiras (CADASTUR) | verificado |
| Pastel e Cia | Lanchonete e Caf? | Rua Professora Guiomar Porto, 65, Centro | Turismo de Barreiras (CADASTUR) | verificado |
| Pizzaria JGL | Pizzaria | Praça Landulfo Alves, 121, Centro | Turismo de Barreiras (CADASTUR) | verificado |
| Restaurante Beira Rio | Restaurante | Av. Ahylon Macedo, 7147, Chácara Candeias | Turismo de Barreiras (CADASTUR) | verificado |
| Restaurante Ondas | Restaurante | Rua 24 de Outubro, 300/301, Centro | Turismo de Barreiras (CADASTUR) | verificado |
| Vintage Hamburgueria Bar e Petiscos | Hamburgueria | Rua 15 de Novembro, Centro Histórico | Turismo de Barreiras (CADASTUR) | verificado |
| Sorveteria Zorzo | Lanchonete e Caf? | Rua Professora Guiomar Porto, 101, Centro | Turismo de Barreiras (CADASTUR) | verificado |
| Subway | Lanchonete e Caf? | Rua Marechal Hermes, 158, Centro | Turismo de Barreiras (CADASTUR) | verificado |
| Picanha do Valdemir | Restaurante | Rua Marechal Deodoro, 507 | OpenStreetMap | parcial |
| Boss | Restaurante | Praça Bailon Boaventura | OpenStreetMap | parcial |
| N B Restaurante | Restaurante | Rua Abílio Faria, 84 | OpenStreetMap | parcial |
| Delícia Gourmet | Restaurante | N?o informado | OpenStreetMap | parcial |
| Galego Gril | Lanchonete e Caf? | N?o informado | OpenStreetMap | parcial |
| Bob's | Hamburgueria | N?o informado | OpenStreetMap | parcial |
| Spoleto | Restaurante | N?o informado | OpenStreetMap | parcial |
| Tapiocaria Sabor da Terra | Lanchonete e Caf? | N?o informado | OpenStreetMap | parcial |
| Kony Sushibar | Restaurante | N?o informado | OpenStreetMap | parcial |
| Deliave | Restaurante | N?o informado | OpenStreetMap | parcial |
| Sushi Lounge | Restaurante | N?o informado | OpenStreetMap | parcial |
| PC Lanches Dogs e Burger's | Hamburgueria | N?o informado | OpenStreetMap | parcial |
| Espaço de Eventos Javan | Espa?o de Eventos | Rua Marechal Deodoro, 535 | OpenStreetMap | parcial |
| Magnum Fest | Casa de Shows | N?o informado | OpenStreetMap | parcial |
| Bambaue Choperia e Petiscaria | Choperia | Av. Ruy Barbosa, 997 | Click&Disk Barreiras | parcial |
| Beer House Choperia e Petiscaria | Choperia | Rua Padre Vieira, 173 | Click&Disk Barreiras | parcial |
| Cerrado Lounge | Bar e Pub | Rua Dom João VI, 798 | Click&Disk Barreiras | parcial |
| Cervejaria do Cais | Choperia | Rua Coronel Magno, 89 | Click&Disk Barreiras | parcial |
| Dom Q'Chopp Restaurante e Galeteria | Choperia | Rua Professora Guiomar Porto, 397 | Click&Disk Barreiras | parcial |
| Bar do Vieira | Bar e Pub | Travessa 15 de Novembro, 25 | Click&Disk Barreiras | parcial |
| Boliche Strike e Cia | Entretenimento | Rua Camaçari, 88 | Click&Disk Barreiras | parcial |
| Arena Universitária | Espa?o de Eventos | Av. Ahylon Macedo, 329 | Click&Disk Barreiras | parcial |
| Bartira Sunset - Bar Restaurante & Eventos | Bar e Pub | Av. Integração, 2137 | Click&Disk Barreiras | parcial |
| Churrascaria Boi Bombar | Restaurante | Av. Ahylon Macedo, 1700 | Click&Disk Barreiras | parcial |
| Bar Cais & Porto | Choperia | Rua Presidente Getúlio Vargas, 483, Beira Rio | Guia Barreiras | parcial |
| SBS Choperia, Whiskeria e Restaurante | Choperia | Rodovia BR 020, KM 31, Ibirapuera | Guia Barreiras | parcial |
| Real Saloon Casa de Shows | Casa de Shows | Av. Benedita Silveira, 1085 | Encontra Barreiras | parcial |
| Choperia do Mineiro | Choperia | N?o informado | Click&Disk Barreiras | parcial |

## Eventos reais verificados

| Evento | Data | Local | Fonte | Observa??o |
|---|---|---|---|---|
| R?veillon 2027 em Barreiras | 31/12/2026, 21h ?s 3h | Pra?a Landulfo Alves, Centro, Barreiras - BA | Prefeitura de Barreiras (14/12/2026) | Atra??es locais + atra??o nacional e queima de fogos; nomes e valor de ingresso n?o divulgados. |
| Barreiras Folia 2027 ? Carnaval Cultural | 5 a 9/02/2027 | Circuito Z? de Hermes, Centro Hist?rico, Barreiras - BA | Prefeitura de Barreiras (01/12/2026) | Programa??o e hor?rios em prepara??o; n?o divulgados. |

## Dados que n?o puderam ser confirmados
- Hor?rio de funcionamento da maioria dos estabelecimentos: apenas o Subway possui hor?rio p?blico confirmado no OpenStreetMap (todos os dias, 11:00?23:30).
- Faixa de pre?o, avalia??es, valores de ingresso dos eventos oficiais e nomes das atra??es do R?veillon 2027.
- Coordenadas de 11 estabelecimentos sem geocodifica??o confi?vel (incluindo Real Saloon Casa de Shows): permanecem nulas e o app informa "n?o informado".
- O endere?o/telefone de estabelecimentos vindos de diret?rios p?blicos pode mudar; o painel admin permite editar, verificar e registrar novas fontes.