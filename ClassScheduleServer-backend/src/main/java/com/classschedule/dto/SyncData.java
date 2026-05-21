package com.classschedule.dto;

import com.classschedule.entity.Course;
import com.classschedule.entity.Semester;
import com.classschedule.entity.TimeSlot;
import java.util.List;

public class SyncData {

    private List<Course> courses;
    private List<TimeSlotDto> timeSlots;
    private List<Semester> semesters;

    public List<Course> getCourses() { return courses; }
    public void setCourses(List<Course> courses) { this.courses = courses; }
    public List<TimeSlotDto> getTimeSlots() { return timeSlots; }
    public void setTimeSlots(List<TimeSlotDto> timeSlots) { this.timeSlots = timeSlots; }
    public List<Semester> getSemesters() { return semesters; }
    public void setSemesters(List<Semester> semesters) { this.semesters = semesters; }
}
