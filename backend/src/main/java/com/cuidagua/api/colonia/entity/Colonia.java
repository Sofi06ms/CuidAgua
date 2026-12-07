package com.cuidagua.api.colonia.entity;

import com.cuidagua.api.zona.entity.Zona;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

/**
 * Colonia de la ciudad (tabla "colonias", agregada en V3). Cada colonia pertenece a una zona,
 * así los reportes y avisos por colonia también quedan agrupados por zona.
 */
@Entity
@Table(name = "colonias")
@Getter
@Setter
@NoArgsConstructor
public class Colonia {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Integer id;

    @Column(nullable = false, unique = true, length = 100)
    private String nombre;

    @ManyToOne(fetch = FetchType.EAGER, optional = false)
    @JoinColumn(name = "zona_id", nullable = false)
    private Zona zona;
}
