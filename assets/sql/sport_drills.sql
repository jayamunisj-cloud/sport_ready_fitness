INSERT OR IGNORE INTO sport_drills
  (sport_id, name, default_minutes, display_order)
WITH catalog (sport_name, first_drill, second_drill, third_drill) AS (
  VALUES
    ('Football', 'Dribbling', 'Short passing', 'Shooting'),
    ('Badminton', 'Footwork', 'Short serves', 'Rally practice'),
    ('Cricket', 'Catching', 'Throwing', 'Batting practice'),
    ('Basketball', 'Dribbling', 'Layups', 'Free throws'),
    ('Volleyball', 'Serving', 'Passing', 'Setting'),
    ('Tennis', 'Forehand', 'Backhand', 'Serving'),
    ('Table Tennis', 'Forehand drive', 'Backhand push', 'Serving'),
    ('Swimming', 'Kickboard practice', 'Freestyle', 'Backstroke'),
    ('Running', 'Easy jog', 'Running strides', 'Cool-down walk'),
    ('Cycling', 'Easy cycling', 'Pedalling practice', 'Cool-down ride'),
    ('Netball', 'Chest passes', 'Pivot practice', 'Goal shooting'),
    ('Rugby', 'Short passing', 'Catch and pass', 'Support running'),
    ('Field Hockey', 'Stick dribbling', 'Push passes', 'Receiving'),
    ('Futsal', 'Sole control', 'One-touch passing', 'Finishing'),
    ('Handball', 'Passing', 'Ball handling', 'Goal shooting'),
    ('Baseball', 'Glove catching', 'Ground-ball fielding', 'Tee batting'),
    ('Softball', 'Underhand tosses', 'Glove catching', 'Tee batting'),
    ('Squash', 'Forehand drives', 'Backhand drives', 'Court movement'),
    ('Pickleball', 'Dink practice', 'Serve returns', 'Volley control'),
    ('Padel', 'Forehand control', 'Backhand control', 'Volley practice'),
    ('Beach Volleyball', 'Forearm passing', 'Target serving', 'Setting'),
    ('Ultimate Frisbee', 'Backhand throws', 'Forehand throws', 'Catching'),
    ('Golf', 'Putting', 'Chipping', 'Half swings'),
    ('Bowling', 'Approach steps', 'Release practice', 'Target aiming'),
    ('Rowing', 'Stroke sequencing', 'Steady strokes', 'Recovery rhythm'),
    ('Kayaking', 'Forward strokes', 'Sweep strokes', 'Straight-line paddling'),
    ('Athletics', 'Running form', 'Start practice', 'Relay handovers'),
    ('Gymnastics', 'Balance holds', 'Body shapes', 'Landing practice'),
    ('Orienteering', 'Map reading', 'Compass practice', 'Route planning'),
    ('Water Polo', 'Passing', 'Ball handling', 'Target shooting')
),
drill_positions (position) AS (
  VALUES (1), (2), (3)
)
SELECT
  s.id,
  CASE p.position
    WHEN 1 THEN c.first_drill
    WHEN 2 THEN c.second_drill
    ELSE c.third_drill
  END,
  5,
  p.position
FROM catalog AS c
JOIN sports AS s ON s.name = c.sport_name
CROSS JOIN drill_positions AS p;