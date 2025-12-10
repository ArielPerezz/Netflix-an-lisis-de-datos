create schema netflix_data;
/*Lo primero que hago es revisar mi archivo de csv y ver si todos los registros tienen la misma estructura, mas alla de datos faltantes.
Veo que esto no es así, hay dos registros que estan separados en dos filas por un error de la base.
Los corrijo a mano ya que solo son 2 e importo los datos. */

/*Primero realizo un análisis exploratorio de los datos, para ver el estado general de la base*/
select	*
from	data;

select	count(*)	as registros
from	data;
/*Reviso que tipo de columnas tengo*/
select	column_name,
		data_type,
        is_nullable
from	information_schema.columns
where	table_name = "data"
and		table_schema="netflix_data";




/*Tengo columnas con datos faltantes?*/
select	sum(case when cast ="" then 1 else 0 end) as elencos_faltantes,
		count(*) as total
from	data;

select	sum(case when country ="" then 1 else 0 end) as paises_faltantes,
		count(*) as total
from	data;

select	sum(case when date_Added=0 then 1 else 0 end) as fechas_faltantes,
		count(*) as total
from	data;
 
/*Puedo convertir la columna date_added en una columna de fechas?*/
update data
set date_added= str_to_date(date_Added, '%d/%m/%Y');

/* Hay un dato puntual que esta escrito como texto, entonces lo cambio*/
update	data
set		date_added = "31/03/2017"
where	date_added = "March 31, 2017";

/*Vuelvo a probar el comando de la linea 35 y compruebo que ahora pudo convertir la columna de formato texto a fecha.*/


select	min(date_added) as fecha_min,
		max(date_Added) as fecha_max
from	data;

/*Aca veo que tengo registros sin dato en date_added y que al converitr la columna a fecha los cambió a 0000-00-00.
Los voy a cambiar por null para que no interfieran con mis cálculos de fechas.*/

update	data
set		date_added = null
where	date_added = 0000-00-00;
/*Ahora veo que la fecha mas antigua en date_added es de enero de 2008, al volver a ejecutar el comando de la linea 56*/

/*Tambien hay en la columna rating 3 registros que corresponden a la columna duration.
Vamos a mover esos registros a la columna duration y sacarlos de rating.*/
update data
set duration = rating,
	rating = null
where rating like "%min%";

/*También vemos que la columna duration tiene el número de temporadas para las series, y cantidad de minutos para las películas*/
/*Vamos a crear una columna que diga el número de temporadas para las series y otra con los minutos para las películas*/
alter table data add temporadas_series int;
update data set temporadas_series = case when duration like "%Season%" then cast(regexp_substr(duration, '[0-9]+') as unsigned)
else null end;

alter table data add minutos_peliculas int;
update data set minutos_peliculas = case when duration like "%min%" then cast(regexp_substr(duration, '[0-9]+') as unsigned)
else null end;
/*Esto nos va a facilitar hacer un análisis de los contenidos según su duración*/


/*El id de los shows empieza con s, vamos a sacar esta letra*/
update data set show_id = substring(show_id, 2);
alter table data change show_id show_id int;

/*Otra cosa que notamos es en la columna cast hay muchos de los actores que participaron en cada serie/película.
Vamos a crear una nueva tabla en la que tenemos individualmente a cada actor con cada uno de los id de las producciónes en las que estuvo*/

create table actores_por_show as
with recursive actores as(
select show_id,
trim(substring_index(cast,",",1)) as actor,
trim(substring(cast, length(substring_index(cast,",",1)) + 2)) as restante
from data
union all
select show_id,
trim(substring_index(restante, ",",1)) as actor,
trim(substring(restante, length(substring_index(restante,",",1)) + 2))
from actores
where restante<>"")
select show_id,
actor
from actores
where actor <>"";

/*Hay mas datos que cambiar? Tenemos por ejemplo shows con mas de un pais en la columna pais?*/
/*Vamos a revisarlo buscando registros que tengan una coma en esta columna*/
select	*
from	data
where	country like "%,%";

/*Vemos que hay registros que tienen mas de un pais, entonces vamos a hacer lo mismo que con los actores.
Vamos a crear una tabla en la que aparezca cada uno d elos paises con los id de los shows en los que figuran*/
create table paises_por_show as
with recursive paises as(
select show_id,
trim(substring_index(country,",",1)) as pais,
trim(substring(country,length(substring_index(country,",",1))+2)) as restante
from data
union all
select show_id,
trim(substring_index(restante, ",",1)) as pais,
trim(substring(restante, length(substring_index(restante,",",1)) + 2))
from paises
where restante <>"")
select show_id,
pais
from paises
where pais<>"";

/*Revisemos a continuación si hay shows con más de un genero.*/
select	*
from	data
where	listed_in like "%,%";

/*Los hay, por lo que hacemos lo mismo que con actores y paises armando otra tabla*/
create table generos_por_show as
with recursive generos as(
select show_id,
trim(substring_index(listed_in,",",1)) as genero,
trim(substring(listed_in,length(substring_index(listed_in,",",1))+2)) as restante
from data
union all
select show_id,
trim(substring_index(restante, ",",1)) as genero,
trim(substring(restante, length(substring_index(restante,",",1)) + 2))
from generos
where restante <>"")
select show_id,
genero
from generos
where genero<>"";

/*Lo repetimos tambien con los directores*/
select	*
from	data
where	director like "%,%";

create table directores_por_show as
with recursive directores as(
select show_id,
trim(substring_index(director,",",1)) as director_ind,
trim(substring(director,length(substring_index(director,",",1))+2)) as restante
from data
union all
select show_id,
trim(substring_index(restante, ",",1)) as director_ind,
trim(substring(restante, length(substring_index(restante,",",1)) + 2))
from directores
where restante <>"")
select show_id,
director_ind
from directores
where director_ind<>"";

/*Como podemos controlar que no perdimos datos al crear nuevas tablas?
Lo que podemos ahcer es contar cuantos shows tenemos, por ejemplo, sin un elenco cargado en la tabla original
y compararlo con cuantos valores nulos obtenemos al hacer un join con la nueva tabla de actores_por_show*/

select sum(case when d.cast = "" then 1 else 0 end) 
- sum(case when a.show_id is null then 1 else 0 end) as control
from data d
left join
actores_por_show a
on d.show_id = a.show_id;

/*Este calculo devuelve 0, por lo que sabemos que no perdimos valores creando la tabla actores_por_show*/

/*Repito este control con las directores, generos y paises y compruebo que en todos los casos da 0*/

select sum(case when d.country = "" then 1 else 0 end) 
- sum(case when p.show_id is null then 1 else 0 end) as control
from data d
left join
paises_por_show p
on d.show_id = p.show_id;

select sum(case when d.director = "" then 1 else 0 end) 
- sum(case when i.show_id is null then 1 else 0 end) as control
from data d
left join
directores_por_show i
on d.show_id = i.show_id;

select sum(case when d.listed_in = "" then 1 else 0 end) 
- sum(case when g.show_id is null then 1 else 0 end) as control
from data d
left join
generos_por_show g
on d.show_id = g.show_id;

/*Con estas transformaciones, ya pòdemos crear una tabla nueva con los datos no normalizados, y conectarla con las tablas que creamos.
La tabla data va a quedar pero no se va a utilizar para el análisis*/
create table datos_shows(
id int primary key,
type varchar(10),
title varchar(200),
date_added date,
release_year int,
temporadas_series int,
minutos_peliculas int,
description varchar(3000));


insert into datos_shows
	select
		show_id,
        type,
        title,
        date_added,
        release_year,
        temporadas_series,
        minutos_peliculas,
        description
	from data;
 
 /*Vamos a crear las relaciones entre tablas*/
 
 alter table actores_por_show
 add constraint fk_elenco_show
 foreign key (show_id)
 references datos_shows(id);
 
 alter table directores_por_show
 add constraint fk_director_show
 foreign key (show_id)
 references datos_shows(id);


alter table generos_por_show
 add constraint fk_genero_show
 foreign key (show_id)
 references datos_shows(id);
       
alter table paises_por_show
 add constraint fk_pais_show
 foreign key (show_id)
 references datos_shows(id);
 
 /*Veo que me faltó agregar el dato del rating de los shows, lo agrego ahora*/
 alter table datos_shows add column rating varchar(30);
 
update datos_shows ds
join data d on ds.id = d.show_id
set ds.rating = d.rating;
