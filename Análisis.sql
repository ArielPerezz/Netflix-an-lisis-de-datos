/*Ya habiendo revisado y normalizado los datos, podemos comenzar a analizar la información.*/
/*Cuantos show tengo en total? Cuantas películas, cuantas series?*/
select	*
from	datos_shows;

with	tabla_aux as(
		select	id,
		case when	type = "Movie" then 1 else 0 end as var_peliculas,
		case when	type = "TV Show" then 1 else 0 end as var_series
		from	datos_shows)
select	count(*)	as shows,
		sum(var_peliculas) as Peliculas,
        sum(var_peliculas) / count(*) as Porcentaje_peliculas,
        sum(var_series) as Series,
        sum(var_series) / count(*) as Porcentaje_series
from	tabla_aux;
/*Tengo casi un 70% de películas*/


/*Que tan antigua es mi cartelera de shows? */
with	tabla_decadas as(
		select	id,
        floor(release_year/10)*10 as decada_estreno
        from	datos_shows),
porcentajes_por_decada as(
select	decada_estreno,
		count(*) as cantidad_shows,
        count(*) * 100 / sum(count(*)) over() as porcentaje_decada
from	tabla_decadas
group by	decada_estreno
order by	decada_estreno)
select	decada_estreno,
		cantidad_shows,
        porcentaje_decada,
        sum(porcentaje_decada) over(order by decada_estreno) as porcentaje_acumulado
from	porcentajes_por_decada
order by	decada_estreno;
/*El show mas antiguo que tengo es de la decada de 1920, el 6% de la cartelera es del siglo pasado*/

/*Tengo alguna película en la que falte el dato de la duración?*/
select	*
from	datos_shows
where	minutos_peliculas is null
and type = "Movie";
/*Ahora se que hay una película que no estoy teniendo en cuenta, pero esto es a título informativo porque sql ignora estos valores nulos a la hora de hacer cálculos.*/

/*Cuantos minutos duran en promedio las películas que tengo? Cuanto duran en promedio para cada decada de realización?*/
select	avg(minutos_peliculas) as duración_promedio
from	datos_shows
where	type = "Movie";

with	tabla_decadas_peliculas as(
		select	id,
        floor(release_year/10)*10 as decada_estreno,
        minutos_peliculas
        from	datos_shows
        where	type = "Movie")
select	decada_estreno,
		count(minutos_peliculas) as peliculas_realizadas,
		avg(minutos_peliculas) as duracion_promedio
from	tabla_decadas_peliculas
group by	decada_estreno
order by	decada_estreno;
/*Vemos que para las últimas décadas se redujo un poco la duración promedio de las películas*/

/*Mirando las películas, tengo valores nulos en la cantidad de temporadas?*/
select	*
from	datos_shows
where	temporadas_series is null
and type = "TV Show";
/*No hay*/

/*Cuantas temporadas duran en promedio las series que tengo? Cuanto duran en promedio para cada decada de realización?*/
select	avg(temporadas_series) as duración_promedio
from	datos_shows
where	type = "TV Show";

with	tabla_decadas_series as(
		select	id,
        floor(release_year/10)*10 as decada_estreno,
        temporadas_series
        from	datos_shows
        where	type = "TV Show")
select	decada_estreno,
		count(temporadas_Series) as series_realizadas,
		avg(temporadas_series) as duracion_promedio
from	tabla_decadas_series
group by	decada_estreno
order by	decada_estreno;
/*También vemos una reducción en la duración de las series realizadas en las últimas dos décadas.*/

/*En que rango de tiempo se agregaron los shows que tengo en mi base?*/
select	min(date_added) as minimo,
		max(date_added) as maximo
from	datos_shows;
/*Tengo shows agregados entre enero de 2008 y septiembre de 2021*/

/*Cuantos shows se agregaron por año? Cuantos de ellos son series, cuantos películas?*/
 with tabla_pivot as(
	select	id,
			year(date_added) as año_agregado,
            case when type = "TV Show" then 1 else 0 end as contador_series,
            case when type = "Movie" then 1 else 0 end as contador_peliculas
            from	datos_shows)
select	año_agregado,
		count(id) as cantidad_shows,
        sum(contador_series) as cantidad_series,
        sum(contador_peliculas) as cantidad_peliculas,
        count(id) -  sum(contador_series) - sum(contador_peliculas) as control
from	tabla_pivot
group by	año_agregado
order by	año_agregado;
/*Podemos ver que a partir de 2016 se agregaron más de 100 shows al año, con el pico de shows agregados alcanzado en 2019, y disminuyendo para 2020 y 2021.
/*Vemos que en todos los años se agregan mas películas que series, como ya comprobamos antes para la cantidad total.*/

/*Como es la composición si agrupo a mis shows por rating? Y si quiero ver cuantos shows tengo por rating y década de realización del show?*/
select	rating,
		count(*) /(select	count(*)
					from	datos_shows) as porcentaje
from	datos_shows
group by	rating
order by	porcentaje desc;

create temporary table tabla_Decadas as
select rating,
       FLOOR(release_year/10)*10 as decada
from datos_shows;


select	group_concat(distinct concat(
			'sum(case when rating =''',rating,''' then 1 else 0 end) as`',rating,'`'))
		into	@cols
from	tabla_decadas;
set	@sql = concat('select decada, ', @cols,' from tabla_decadas group by decada order by decada');
select @sql;
prepare stmt from @sql;
execute stmt;
deallocate prepare stmt;

/*Para hacer un análisis por actor creamos una view cruzando el show con su actor*/
create view datos_con_actores as 
select	d.*,
		a.actor
from	datos_shows d
left join	actores_por_show a
on d.id = a.show_id;
select	*
from	datos_con_actores;

/*Cual es el actor que participa en mas shows?*/
select	actor,
		count(*) as cantidad_total
from	datos_con_actores
where actor is not null
group by	actor
order by	count(*) desc
limit 1;

/*Cual es el actor que aparece en mas series? El que aparece en mas peliculas?*/
select	actor,
		count(*) as cantidad_series
from	datos_con_actores
where actor is not null
and	type = "TV Show"
group by	actor
order by	count(*) desc
limit	1;

select	actor,
		count(*) as cantidad_peliculas
from	datos_con_actores
where actor is not null
and	type = "Movie"
group by	actor
order by	count(*) desc
limit	1;

/*Cual es el actor que aparece en mas shows, por década de realización*/
with shows_Actor_decada as(
	select	floor(release_year/10)*10 as decada,
			actor,
            count(id) as cantidad_shows
	from	datos_con_actores
    where	actor is not null
    group by	actor,decada),
datos_con_ranking as(
	select	decada,
			actor,
			cantidad_shows,
			rank() over(partition by decada order by cantidad_shows desc) as ranking
	from	shows_actor_decada
	order by	decada)
select	decada,
		actor,
        cantidad_shows
from	datos_con_ranking
where	ranking = 1
order by	decada;

/*Cual es el actor que parece en mas shows por género?*/
create view datos_actores_genero as
	select	d.*,
			a.actor,
            g.genero
	from	datos_shows d
    left join
    actores_por_show a
    on d.id = a.show_id
    left join generos_por_show g
    on d.id = g.show_id;
 
 with ranking_por_genero as(
	select	count(*) as cantidad_shows,
			actor,
			genero,
			rank()over(partition by genero order by count(*) desc) as ranking_shows
	from	datos_Actores_genero
	where	actor is not null
	group by	actor,
				genero)
select	*
from	ranking_por_genero
where	ranking_shows = 1
order by	genero;
/*Cual es el actor que tiene shows de mas géneros distintos?*/

select 
    actor,
    count(distinct genero) as cantidad_generos
from datos_actores_genero
where actor is not null
group by actor
order by cantidad_generos desc;

/*Cual es la composición de los shows por género, en total y para cada década de realización?
Como cada show puede tener mas de un genero, las suma de estos indicadores puede dar mas de 1, tanto en el total como en la segmentación por década.*/

create view datos_con_genero as 
select	d.*,
		g.genero
from	datos_shows d
left join	generos_por_show g
on d.id = g.show_id;

select	*
from	datos_con_genero;
select	genero,
		count(*)/(select	count(*)
                    from	datos_shows) * 100
		as porcentaje
from	datos_con_genero
group by	genero
order by	porcentaje desc;


create temporary table genero_decada as
	select	id,
			genero,
            floor(release_year/10)*10 as decada
	from	datos_con_genero;
SET SESSION group_concat_max_len = 1000000;
select	group_concat(distinct concat(
			'sum(case when genero = ''',replace(genero, '''', ''''''),''' then 1 else 0 end) / count(distinct id) as `',REPLACE(genero, '`', ''),'`'))
            into @cols
from	genero_decada;
set		@sql = concat('select decada, ', @cols,' from genero_decada group by decada order by decada');
select	@sql;
prepare stmt2 from @sql;
execute stmt2;
deallocate prepare stmt2;

/*Mirando los datos por pais, que paises figuran en mas shows? Cual es el pais con mas shows realizados por década?*/
create view datos_con_pais as 
select	d.*,
		p.pais
from	datos_shows d
left join	paises_por_show p
on d.id = p.show_id;

select	count(distinct id) cantidad_shows,
		pais
from	datos_con_pais
where	pais is not null
group by	pais
order by	cantidad_shows desc;

with tabla_pais_decada as(
	select	id,
			pais,
			floor(release_year/10)*10 as decada
	from	datos_con_pais),
total_pais_decada as(
	select	count(distinct id) as cantidad_shows,
			pais,
			decada
	from	tabla_pais_Decada
	group by	pais,
				decada),
ranking_pais_decada as(
	select	decada,
			pais,
            cantidad_shows,
            rank()over(partition by decada order by cantidad_shows desc) as ranking_Decada
	from	total_pais_decada)
select	decada,
		pais,
        cantidad_shows
from	ranking_pais_decada
where	ranking_decada = 1;

/* Se ve un predominio claro de Estados Unidos, en el total y separando por década también*/

/*Cuanto duran en promedio las series por país? Y las películas*/
select	avg(minutos_peliculas) as duracion_promedio_peliculas,
		count(id) as cantidad_peliculas,
		pais
from	datos_con_pais
where	type = "Movie"
group by	pais
order by	duracion_promedio_peliculas desc;
		
select	avg(temporadas_series) as temporadas_promedio_series,
		count(id) as cantidad_series,
		pais
from	datos_con_pais
where	type = "TV Show"
group by	pais
order by	temporadas_promedio_series desc;

/*Cuales son los directores que aparecen en mas películas? Y en mas series?*/
create view datos_con_director as 
select	d.*,
		di.director_ind as director
from	datos_shows d
left join	directores_por_show di
on d.id = di.show_id;

select	count(id) as cantidad_peliculas,
		director
from	datos_con_director
where	type = "Movie"
and director is not null
group by	director
order by	cantidad_peliculas desc;

select	count(distinct id) as cantidad_series,
		director
from	datos_con_director
where	type = "TV show"
and director is not null
group by	director
order by	cantidad_series desc;

/*Cuales son las combinaciones actor-director que más veces ocurren en los shows que tenemos?*/
create view	datos_actor_director as(
select	d.*,
		a.actor,
        di.director_ind as director
from	datos_shows d
left join	actores_por_show a
on		d.id = a.show_id
left join	directores_por_show di
on		d.id = di.show_id);

select	count(distinct id) as cantidad_shows,
		actor,
        director
from	datos_actor_director
where	actor is not null
and		director is not null
group by	actor,
			director
order by	cantidad_shows desc;



