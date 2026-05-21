package com.classschedule.dto;

import com.classschedule.entity.Course;
import java.util.List;

public class BatchImportRequest {

    private Long semesterId;
    private List<Course> courses;
    private String csvData;

    public Long getSemesterId() { return semesterId; }
    public void setSemesterId(Long semesterId) { this.semesterId = semesterId; }
    public List<Course> getCourses() { return courses; }
    public void setCourses(List<Course> courses) { this.courses = courses; }
    public String getCsvData() { return csvData; }
    public void setCsvData(String csvData) { this.csvData = csvData; }
}
