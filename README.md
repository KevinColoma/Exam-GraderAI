# Exam Grader 📄🤖

**Exam Grader** es una aplicación móvil para Android que automatiza el proceso de corrección de evaluaciones impresas mediante el uso de Inteligencia Artificial. La aplicación permite generar exámenes en PDF, escanear hojas de respuestas y calcular automáticamente la calificación de los estudiantes, reduciendo el tiempo y los errores asociados a la corrección manual.

Este proyecto fue desarrollado como parte de la asignatura **Desarrollo de Aplicaciones Móviles** en la **Universidad de las Fuerzas Armadas ESPE**.

---

## 🚀 Características Principales

- Gestión de materias, estudiantes, pruebas y preguntas (CRUD).
- Importación de bancos de preguntas en formato **AIKEN** y **XML de Moodle**.
- Generación de exámenes en **PDF** con hoja de respuestas optimizada para escaneo.
- Corrección automática de exámenes mediante **Inteligencia Artificial**.
- Almacenamiento de resultados con respaldo de imágenes.
- Exportación de calificaciones a **Excel (.xlsx)**.
- Interfaz intuitiva orientada al uso docente.

---

## 🧠 Tecnologías Utilizadas

- **Flutter / Dart** – Desarrollo de la aplicación móvil.
- **Google Gemini (IA)** – Análisis de imágenes y reconocimiento de respuestas.
- **SQLite / Base de datos local** – Almacenamiento de información académica.
- **PDF** – Generación de exámenes y hojas de respuestas.
- **Excel** – Exportación de resultados.

---
## 📂 Estructura General del Proyecto

```text
lib/
├── models/   
   # Modelos de datos (Estudiante, Prueba, Pregunta, etc.)
├── services/ 
   # Servicio IA, generación de PDF y exportación Excel
├── screens/  
   # Pantallas principales de la aplicación
├── widgets/  
   # Componentes reutilizables de la interfaz
└── main.dart 
   # Punto de entrada de la aplicación


---

## 📝 Flujo de Uso de la Aplicación

1. Crear materias y registrar estudiantes.
2. Crear pruebas y asociarlas a una materia.
3. Importar preguntas desde archivos AIKEN o XML.
4. Generar el examen en PDF y proceder a su impresión.
5. Escanear la hoja de respuestas usando la cámara del dispositivo.
6. Obtener la calificación automática.
7. Exportar los resultados a un archivo Excel.

---

## 📊 Exportación de Resultados

La aplicación permite generar un archivo **Excel** con la siguiente información:

- Estudiante  
- Materia  
- Docente  
- Prueba  
- Fecha de calificación  
- Nota final  

Esto facilita el análisis, respaldo y gestión de calificaciones.

---

## 📄 Documentación

El repositorio incluye:
- Manual de Usuario en LaTeX
- Código comentado y documentado
- Ejemplos de generación de PDF y Excel

---

## 👨‍💻 Autor

**Kevin Coloma**  
Estudiante de Ingeniería en Software  
Universidad de las Fuerzas Armadas ESPE  

---

## 📌 Licencia

Este proyecto se desarrolla con fines **académicos y educativos**.  
Su uso, modificación y distribución quedan sujetos a los lineamientos establecidos por la institución.

---

## ⭐ Nota Final

Exam Grader busca aportar a la **transformación digital del ámbito educativo**, integrando tecnologías móviles e Inteligencia Artificial para mejorar los procesos de evaluación académica.
