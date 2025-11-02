import React, { useState, useEffect } from "react";
import { useAuth } from "../contexts/AuthContext";
import { useNavigate } from "react-router-dom";
import axios from "axios";

const AdminDashboard = () => {
  const { user, logout, API_BASE } = useAuth();
  const navigate = useNavigate();
  const [trains, setTrains] = useState([]);
  const [bookings, setBookings] = useState([]);
  const [showAddTrain, setShowAddTrain] = useState(false);
  const [editingTrain, setEditingTrain] = useState(null);
  const [newTrain, setNewTrain] = useState({
    train_number: "",
    train_name: "",
    railway_id: 1,
    source_station: "",
    destination_station: "",
    departure_time: "",
    arrival_time: "",
    total_seats: 400,
    base_fare: 0,
    train_type: "Express",
  });
  const [activeTab, setActiveTab] = useState("trains");
  const [procResult, setProcResult] = useState(null);
  const [procLoading, setProcLoading] = useState(false);
  const [revenueRailwayId, setRevenueRailwayId] = useState(1);
  const [procBookData, setProcBookData] = useState({ p_user_id: "", p_train_id: "", p_passengers_count: 1, p_payment_method: "credit_card" });

  useEffect(() => {
    fetchTrains();
    fetchBookings();
  }, []);

  const fetchTrains = async () => {
    try {
      const response = await axios.get(`${API_BASE}/admin/trains`);
      setTrains(response.data);
    } catch (error) {
      console.error("Error fetching trains:", error);
    }
  };

  const fetchBookings = async () => {
    try {
      const response = await axios.get(`${API_BASE}/admin/bookings`);
      setBookings(response.data);
    } catch (error) {
      console.error("Error fetching bookings:", error);
    }
  };

  const addTrain = async (e) => {
    e.preventDefault();
    try {
      await axios.post(`${API_BASE}/trains`, newTrain);
      setShowAddTrain(false);
      setNewTrain({
        train_number: "",
        train_name: "",
        railway_id: 1,
        source_station: "",
        destination_station: "",
        departure_time: "",
        arrival_time: "",
        total_seats: 400,
        base_fare: 0,
        train_type: "Express",
      });
      fetchTrains();
      alert("Train added successfully!");
    } catch (error) {
      alert(
        "Error adding train: " +
          (error.response?.data?.detail || "Unknown error")
      );
    }
  };

  const updateTrain = async (e) => {
    e.preventDefault();
    try {
      await axios.put(`${API_BASE}/trains/${editingTrain.train_id}`, editingTrain);
      setEditingTrain(null);
      fetchTrains();
      alert("Train updated successfully!");
    } catch (error) {
      alert(
        "Error updating train: " +
          (error.response?.data?.detail || "Unknown error")
      );
    }
  };

  const deleteTrain = async (trainId) => {
    if (!window.confirm("Are you sure you want to delete this train?")) {
      return;
    }
    
    try {
      await axios.delete(`${API_BASE}/trains/${trainId}`);
      fetchTrains();
      alert("Train deleted successfully!");
    } catch (error) {
      alert(
        "Error deleting train: " +
          (error.response?.data?.detail || "Unknown error")
      );
    }
  };

  const startEditTrain = (train) => {
    setEditingTrain({
      ...train,
      departure_time: new Date(train.departure_time).toISOString().slice(0, 16),
      arrival_time: new Date(train.arrival_time).toISOString().slice(0, 16),
    });
  };

  const handleLogout = () => {
    logout();
    navigate("/login");
  };

  return (
    <div className="dashboard">
      <header className="dashboard-header">
        <div className="header-content">
          <h1>Admin Dashboard</h1>
          <div className="user-info">
            <span>Welcome, {user?.username}</span>
            <button onClick={handleLogout} className="logout-button">
              Logout
            </button>
          </div>
        </div>
      </header>

      <nav className="dashboard-nav">
        <div className="nav-content">
          <button
            onClick={() => setActiveTab("trains")}
            className={`nav-button ${activeTab === "trains" ? "active" : ""}`}
          >
            Manage Trains
          </button>
          <button
            onClick={() => setActiveTab("bookings")}
            className={`nav-button ${activeTab === "bookings" ? "active" : ""}`}
          >
            All Bookings
          </button>
          <button
            onClick={() => setActiveTab("procedures")}
            className={`nav-button ${activeTab === "procedures" ? "active" : ""}`}
          >
            Procedures
          </button>
        </div>
      </nav>

      <main className="dashboard-main">
        {activeTab === "trains" && (
          <div className="tab-content">
            <div className="card">
              <div className="card-header">
                <h2>Manage Trains</h2>
                <button
                  onClick={() => setShowAddTrain(true)}
                  className="add-button"
                >
                  Add New Train
                </button>
              </div>

              {showAddTrain && (
                <div className="add-flight-form">
                  <h3>Add New Train</h3>
                  <form onSubmit={addTrain} className="flight-form">
                    <input
                      type="text"
                      placeholder="Train Number"
                      value={newTrain.train_number}
                      onChange={(e) =>
                        setNewTrain({
                          ...newTrain,
                          train_number: e.target.value,
                        })
                      }
                      className="form-input"
                      required
                    />
                    <input
                      type="text"
                      placeholder="Train Name"
                      value={newTrain.train_name}
                      onChange={(e) =>
                        setNewTrain({
                          ...newTrain,
                          train_name: e.target.value,
                        })
                      }
                      className="form-input"
                      required
                    />
                    <input
                      type="text"
                      placeholder="Source Station"
                      value={newTrain.source_station}
                      onChange={(e) =>
                        setNewTrain({
                          ...newTrain,
                          source_station: e.target.value,
                        })
                      }
                      className="form-input"
                      required
                    />
                    <input
                      type="text"
                      placeholder="Destination Station"
                      value={newTrain.destination_station}
                      onChange={(e) =>
                        setNewTrain({
                          ...newTrain,
                          destination_station: e.target.value,
                        })
                      }
                      className="form-input"
                      required
                    />
                    <input
                      type="datetime-local"
                      placeholder="Departure Time"
                      value={newTrain.departure_time}
                      onChange={(e) =>
                        setNewTrain({
                          ...newTrain,
                          departure_time: e.target.value,
                        })
                      }
                      className="form-input"
                      required
                    />
                    <input
                      type="datetime-local"
                      placeholder="Arrival Time"
                      value={newTrain.arrival_time}
                      onChange={(e) =>
                        setNewTrain({
                          ...newTrain,
                          arrival_time: e.target.value,
                        })
                      }
                      className="form-input"
                      required
                    />
                    <input
                      type="number"
                      placeholder="Total Seats"
                      value={newTrain.total_seats}
                      onChange={(e) =>
                        setNewTrain({
                          ...newTrain,
                          total_seats: parseInt(e.target.value),
                        })
                      }
                      className="form-input"
                      required
                    />
                    <input
                      type="number"
                      placeholder="Base Fare"
                      value={newTrain.base_fare}
                      onChange={(e) =>
                        setNewTrain({
                          ...newTrain,
                          base_fare: parseFloat(e.target.value),
                        })
                      }
                      className="form-input"
                      required
                    />
                    <select
                      value={newTrain.train_type}
                      onChange={(e) =>
                        setNewTrain({
                          ...newTrain,
                          train_type: e.target.value,
                        })
                      }
                      className="form-input"
                    >
                      <option value="Express">Express</option>
                      <option value="Superfast">Superfast</option>
                      <option value="Local">Local</option>
                      <option value="Passenger">Passenger</option>
                    </select>
                    <div className="form-actions">
                      <button type="submit" className="submit-button">
                        Add Train
                      </button>
                      <button
                        type="button"
                        onClick={() => setShowAddTrain(false)}
                        className="cancel-button"
                      >
                        Cancel
                      </button>
                    </div>
                  </form>
                </div>
              )}

              {editingTrain && (
                <div className="add-flight-form">
                  <h3>Edit Train</h3>
                  <form onSubmit={updateTrain} className="flight-form">
                    <input
                      type="text"
                      placeholder="Train Number"
                      value={editingTrain.train_number}
                      onChange={(e) =>
                        setEditingTrain({
                          ...editingTrain,
                          train_number: e.target.value,
                        })
                      }
                      className="form-input"
                      required
                    />
                    <input
                      type="text"
                      placeholder="Train Name"
                      value={editingTrain.train_name}
                      onChange={(e) =>
                        setEditingTrain({
                          ...editingTrain,
                          train_name: e.target.value,
                        })
                      }
                      className="form-input"
                      required
                    />
                    <input
                      type="text"
                      placeholder="Source Station"
                      value={editingTrain.source_station}
                      onChange={(e) =>
                        setEditingTrain({
                          ...editingTrain,
                          source_station: e.target.value,
                        })
                      }
                      className="form-input"
                      required
                    />
                    <input
                      type="text"
                      placeholder="Destination Station"
                      value={editingTrain.destination_station}
                      onChange={(e) =>
                        setEditingTrain({
                          ...editingTrain,
                          destination_station: e.target.value,
                        })
                      }
                      className="form-input"
                      required
                    />
                    <input
                      type="datetime-local"
                      placeholder="Departure Time"
                      value={editingTrain.departure_time}
                      onChange={(e) =>
                        setEditingTrain({
                          ...editingTrain,
                          departure_time: e.target.value,
                        })
                      }
                      className="form-input"
                      required
                    />
                    <input
                      type="datetime-local"
                      placeholder="Arrival Time"
                      value={editingTrain.arrival_time}
                      onChange={(e) =>
                        setEditingTrain({
                          ...editingTrain,
                          arrival_time: e.target.value,
                        })
                      }
                      className="form-input"
                      required
                    />
                    <input
                      type="number"
                      placeholder="Total Seats"
                      value={editingTrain.total_seats}
                      onChange={(e) =>
                        setEditingTrain({
                          ...editingTrain,
                          total_seats: parseInt(e.target.value),
                        })
                      }
                      className="form-input"
                      required
                    />
                    <input
                      type="number"
                      placeholder="Base Fare"
                      value={editingTrain.base_fare}
                      onChange={(e) =>
                        setEditingTrain({
                          ...editingTrain,
                          base_fare: parseFloat(e.target.value),
                        })
                      }
                      className="form-input"
                      required
                    />
                    <select
                      value={editingTrain.train_type}
                      onChange={(e) =>
                        setEditingTrain({
                          ...editingTrain,
                          train_type: e.target.value,
                        })
                      }
                      className="form-input"
                    >
                      <option value="Express">Express</option>
                      <option value="Superfast">Superfast</option>
                      <option value="Local">Local</option>
                      <option value="Passenger">Passenger</option>
                    </select>
                    <div className="form-actions">
                      <button type="submit" className="submit-button">
                        Update Train
                      </button>
                      <button
                        type="button"
                        onClick={() => setEditingTrain(null)}
                        className="cancel-button"
                      >
                        Cancel
                      </button>
                    </div>
                  </form>
                </div>
              )}

              <div className="flights-list">
                {trains.map((train) => (
                  <div key={train.train_id} className="flight-card">
                    <div className="flight-info">
                      <h3>{train.train_number} - {train.train_name}</h3>
                      <p className="route">
                        {train.source_station} → {train.destination_station}
                      </p>
                      <p className="flight-time">
                        Departure:{" "}
                        {new Date(train.departure_time).toLocaleString()}
                      </p>
                      <p className="flight-time">
                        Arrival:{" "}
                        {new Date(train.arrival_time).toLocaleString()}
                      </p>
                      <p className="flight-seats">
                        Available Seats: {train.available_seats} /{" "}
                        {train.total_seats}
                      </p>
                      <p className="flight-time">
                        Type: {train.train_type}
                      </p>
                    </div>

                    <div className="flight-actions">
                      <p className="flight-price">₹{train.base_fare}</p>
                      <p
                        className={`flight-status status-${train.train_status}`}
                      >
                        {train.train_status}
                      </p>
                      <div className="flight-buttons">
                        <button
                          onClick={() => startEditTrain(train)}
                          className="edit-button"
                        >
                          Edit
                        </button>
                        <button
                          onClick={() => deleteTrain(train.train_id)}
                          className="delete-button"
                        >
                          Delete
                        </button>
                      </div>
                    </div>
                  </div>
                ))}
              </div>
            </div>
          </div>
        )}

        {activeTab === "bookings" && (
          <div className="tab-content">
            <div className="card">
              <h2>All Bookings</h2>

              <div className="bookings-list">
                {bookings.map((booking) => (
                  <div key={booking.booking_id} className="booking-card">
                    <div className="booking-info">
                      <h3>PNR: {booking.pnr_number}</h3>
                      {booking.train && (
                        <>
                          <p className="route">
                            <strong>{booking.train.train_number} - {booking.train.train_name}</strong>
                          </p>
                          <p className="route">
                            {booking.train.source_station} → {booking.train.destination_station}
                          </p>
                          <p className="booking-detail">
                            <strong>Departure:</strong> {new Date(booking.train.departure_time).toLocaleString('en-US', {
                              weekday: 'short',
                              year: 'numeric',
                              month: 'short',
                              day: 'numeric',
                              hour: '2-digit',
                              minute: '2-digit'
                            })}
                          </p>
                          <p className="booking-detail">
                            <strong>Arrival:</strong> {new Date(booking.train.arrival_time).toLocaleString('en-US', {
                              weekday: 'short',
                              year: 'numeric',
                              month: 'short',
                              day: 'numeric',
                              hour: '2-digit',
                              minute: '2-digit'
                            })}
                          </p>
                        </>
                      )}
                      <p className="booking-detail">
                        <strong>User ID:</strong> {booking.user_id} | <strong>Passengers:</strong> {booking.passengers_count}
                      </p>
                      <p className="booking-time">
                        <strong>Booked on:</strong>{" "}
                        {new Date(booking.booking_date).toLocaleString('en-US', {
                          weekday: 'short',
                          year: 'numeric',
                          month: 'short',
                          day: 'numeric',
                          hour: '2-digit',
                          minute: '2-digit'
                        })}
                      </p>
                      <p className="booking-status">
                        Status:{" "}
                        <span className={`status-${booking.booking_status}`}>
                          {booking.booking_status}
                        </span>
                      </p>
                    </div>

                    <div className="booking-actions">
                      <p className="booking-amount">₹{booking.total_amount}</p>
                      <p className="payment-status">
                        Payment: {booking.payment_status}
                      </p>
                      {booking.booking_status !== 'cancelled' && booking.booking_status !== 'completed' && (
                        <button
                          className="cancel-button"
                          onClick={async () => {
                            if (!window.confirm('Cancel this booking?')) return;
                            try {
                              await axios.post(`${API_BASE}/bookings/${booking.booking_id}/cancel`);
                              alert('Booking cancelled');
                              fetchBookings();
                              fetchTrains();
                            } catch (err) {
                              alert('Cancellation failed: ' + (err.response?.data?.detail || err.message));
                            }
                          }}
                        >
                          Cancel
                        </button>
                      )}
                    </div>
                  </div>
                ))}
              </div>
            </div>
          </div>
        )}

        {activeTab === "procedures" && (
          <div className="tab-content">
            <div className="card">
              <h2>Database Procedures</h2>

              <div style={{ marginBottom: 16 }}>
                <label>Generate Revenue Report (railway id): </label>
                <input
                  type="number"
                  value={revenueRailwayId}
                  onChange={(e) => setRevenueRailwayId(parseInt(e.target.value))}
                  className="form-input"
                  style={{ width: 120, display: "inline-block", marginLeft: 8 }}
                />
                <button
                  onClick={async () => {
                    setProcLoading(true);
                    setProcResult(null);
                    try {
                      const res = await axios.get(`${API_BASE}/procedures/revenue_report/${revenueRailwayId}`);
                      setProcResult(res.data);
                    } catch (err) {
                      setProcResult({ error: err.response?.data || err.message });
                    }
                    setProcLoading(false);
                  }}
                  className="submit-button"
                  style={{ marginLeft: 8 }}
                >
                  Run
                </button>
              </div>

              <div style={{ marginBottom: 16 }}>
                <label>Analyze User Activity: </label>
                <button
                  onClick={async () => {
                    setProcLoading(true);
                    setProcResult(null);
                    try {
                      const res = await axios.get(`${API_BASE}/procedures/analyze_user_activity`);
                      setProcResult(res.data);
                    } catch (err) {
                      setProcResult({ error: err.response?.data || err.message });
                    }
                    setProcLoading(false);
                  }}
                  className="submit-button"
                  style={{ marginLeft: 8 }}
                >
                  Run
                </button>
              </div>

              <div style={{ marginBottom: 16 }}>
                <label>Schedule Train Maintenance: </label>
                <button
                  onClick={async () => {
                    setProcLoading(true);
                    setProcResult(null);
                    try {
                      const res = await axios.get(`${API_BASE}/procedures/schedule_maintenance`);
                      setProcResult(res.data);
                    } catch (err) {
                      setProcResult({ error: err.response?.data || err.message });
                    }
                    setProcLoading(false);
                  }}
                  className="submit-button"
                  style={{ marginLeft: 8 }}
                >
                  Run
                </button>
              </div>

              <hr />
              <h3>Call BookTrainTickets (stored procedure)</h3>
              <div style={{ display: "flex", gap: 8, marginBottom: 8 }}>
                <input placeholder="User ID" className="form-input" value={procBookData.p_user_id} onChange={(e)=>setProcBookData({...procBookData, p_user_id: e.target.value})} />
                <input placeholder="Train ID" className="form-input" value={procBookData.p_train_id} onChange={(e)=>setProcBookData({...procBookData, p_train_id: e.target.value})} />
                <input placeholder="Passengers" type="number" className="form-input" value={procBookData.p_passengers_count} onChange={(e)=>setProcBookData({...procBookData, p_passengers_count: parseInt(e.target.value)})} />
                <select className="form-input" value={procBookData.p_payment_method} onChange={(e)=>setProcBookData({...procBookData, p_payment_method: e.target.value})}>
                  <option value="credit_card">Credit Card</option>
                  <option value="debit_card">Debit Card</option>
                  <option value="upi">UPI</option>
                  <option value="net_banking">Net Banking</option>
                </select>
                <button className="submit-button" onClick={async ()=>{
                  setProcLoading(true); setProcResult(null);
                  try{
                    const res = await axios.post(`${API_BASE}/procedures/book_train_tickets`, procBookData);
                    setProcResult(res.data);
                  }catch(err){ setProcResult({ error: err.response?.data || err.message }); }
                  setProcLoading(false);
                }}>Call</button>
              </div>

              <div className="proc-result">
                {procLoading && <p>Running...</p>}
                {procResult && (
                  <pre style={{ whiteSpace: "pre-wrap", maxHeight: 400, overflow: "auto" }}>
                    {JSON.stringify(procResult, null, 2)}
                  </pre>
                )}
              </div>
            </div>
          </div>
        )}
      </main>
    </div>
  );
};

export default AdminDashboard;
