ANLY 3341 — GROUP PROJECT DATASET
Forest Fires — Weather and Burned Area

WHAT YOU HAVE
517 forest-fire records with calendar categories, weather measurements, fire-weather indices, and burned area in hectares. The full source file is retained.
One row represents one recorded forest-fire observation in Montesinho Natural Park, Portugal.
Size: 517 rows × 13 columns, including outcome/identifier fields where present.

FILES
data.csv — the assigned observations, ready to import into R.
data_dictionary.csv — every column, its source name, meaning, and coding. Blank units mean not specified here; do not invent units.
SOURCE.txt — official source, attribution, license, version, and preparation notes.

POSSIBLE QUESTIONS
These are starting points, not required questions or promised findings. Select a coherent question or develop your own.
1. How do weather conditions and recorded burned-area distributions vary across months?
2. How are temperature, humidity, and wind associated with recorded burned area, and how do large fires influence those comparisons?

COURSE CONNECTIONS
Grouped summaries, distribution plots, scatterplots, correlation, or a carefully interpreted regression. A strong exploratory analysis is suitable; high predictive accuracy is not a requirement. Choose methods that answer your question; you do not need to use every method.

BEFORE ANALYZING
area contains many zeros and a few very large values. Keep zeros and explain any transformation or exclusions; log(area) is undefined at zero. These are recorded fire observations, not a sample of all days: do not infer the probability that a fire starts from monthly record counts. X and Y are map-grid coordinates, not longitude/latitude. Predicting burned area is difficult, so discuss model limits if fitting a model.

GETTING STARTED
Unzip the folder and import data.csv from an R project in that folder. Read the dictionary before converting category codes or handling missing values.
Keep your cleaning decisions and analysis reproducible. Cite the dataset source in your presentation/submission.

PROJECT REMINDER
Follow the course project requirement slides for grading and deliverables. Explain your question, data, analysis, evidence, and limitations. Each group must still demonstrate at least one function extension beyond class, including how it is used and its actual output. Receiving a prepared dataset does not satisfy that extension requirement.
