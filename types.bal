import ballerina/time;

public type PatientDemographics record {
    string name;
    int age;
    string gender;
    string mrn; // Medical record number
};

public type VitalSigns record {
    int systolic;
    int diastolic;
    int heart_rate;
    decimal weight_kg;
    time:Utc updated_at;
};

public type PatientSummary record {
    PatientDemographics demographics;
    string[] problems;
    string[] medications;
    VitalSigns vitals;
    decimal last_a1c; // Most recent HbA1c value
    decimal last_egfr; // Most recent eGFR value
};

public type LabValue record {
    string name;
    decimal value;
    string unit;
    time:Utc collected_at;
};

public type LabResponse record {
    string patient_id;
    LabValue[] labs;
};

public type MedicationOrder record {
    string patient_id;
    string medication;
    string dose;
    string route;
    string frequency;
    string? rationale = ();
};

public type OrderResponse record {
    string order_id;
    string status;
};

public type ErrorResponse record {
    string detail;
};